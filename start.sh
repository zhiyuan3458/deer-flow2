#!/bin/bash

# DeerFlow 启动脚本
# 启动前后端服务，日志输出到控制台（支持 print/console.log 实时显示）

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# 配置
VENV="${VENV:-deer-flow2}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# 清理函数
cleanup() {
    echo ""
    echo -e "${YELLOW}正在停止所有服务...${NC}"
    pkill -f "langgraph dev" 2>/dev/null || true
    pkill -f "uvicorn src.gateway.app:app" 2>/dev/null || true
    pkill -f "next dev" 2>/dev/null || true
    sleep 1
    echo -e "${GREEN}✓ 所有服务已停止${NC}"
    exit 0
}

# 捕获退出信号
trap cleanup INT TERM

# 停止已有服务
echo -e "${YELLOW}检查并停止已有服务...${NC}"
pkill -f "langgraph dev" 2>/dev/null || true
pkill -f "uvicorn src.gateway.app:app" 2>/dev/null || true
pkill -f "next dev" 2>/dev/null || true
sleep 2

# 清理 sandbox 容器
if [ -f "./scripts/cleanup-containers.sh" ]; then
    ./scripts/cleanup-containers.sh deer-flow-sandbox 2>/dev/null || true
fi

echo ""
echo -e "${CYAN}========================================${NC}"
echo -e "${CYAN}  启动 DeerFlow 开发服务器${NC}"
echo -e "${CYAN}========================================${NC}"
echo ""

# 启动 LangGraph 服务器（无缓冲输出，支持 print 实时显示）
echo -e "${BLUE}[LangGraph]${NC} 启动中..."
cd backend
# PYTHONUNBUFFERED=1 确保 Python print 无缓冲输出
# 使用 while read 循环实时处理输出，避免缓冲
PYTHONUNBUFFERED=1 UV_PROJECT_ENVIRONMENT="$VENV" NO_COLOR=1 uv run langgraph dev --no-browser --allow-blocking --no-reload 2>&1 | while IFS= read -r line || [ -n "$line" ]; do 
    echo -e "${BLUE}[LangGraph]${NC} $line"
done &
LANGGRAPH_PID=$!
cd ..
echo $LANGGRAPH_PID > /tmp/deer-flow-langgraph.pid

sleep 3
if kill -0 $LANGGRAPH_PID 2>/dev/null; then
    echo -e "${GREEN}✓ LangGraph 服务器已启动 (localhost:2024)${NC}"
else
    echo -e "${RED}✗ LangGraph 服务器启动失败${NC}"
    cleanup
    exit 1
fi

# 启动 Gateway API（无缓冲输出，支持 print 实时显示）
echo -e "${BLUE}[Gateway]${NC} 启动中..."
cd backend
# PYTHONUNBUFFERED=1 确保 Python print 无缓冲输出
PYTHONUNBUFFERED=1 UV_PROJECT_ENVIRONMENT="$VENV" uv run uvicorn src.gateway.app:app --host 0.0.0.0 --port 8001 2>&1 | while IFS= read -r line || [ -n "$line" ]; do 
    echo -e "${GREEN}[Gateway]${NC} $line"
done &
GATEWAY_PID=$!
cd ..
echo $GATEWAY_PID > /tmp/deer-flow-gateway.pid

sleep 2
if kill -0 $GATEWAY_PID 2>/dev/null; then
    echo -e "${GREEN}✓ Gateway API 已启动 (localhost:8001)${NC}"
else
    echo -e "${RED}✗ Gateway API 启动失败${NC}"
    cleanup
    exit 1
fi

# 启动 Frontend（无缓冲输出，支持 console.log 实时显示）
echo -e "${BLUE}[Frontend]${NC} 启动中..."
cd frontend
# Node.js 默认无缓冲，使用 while read 实时处理输出
pnpm run dev 2>&1 | while IFS= read -r line || [ -n "$line" ]; do 
    echo -e "${CYAN}[Frontend]${NC} $line"
done &
FRONTEND_PID=$!
cd ..
echo $FRONTEND_PID > /tmp/deer-flow-frontend.pid

sleep 3
if kill -0 $FRONTEND_PID 2>/dev/null; then
    echo -e "${GREEN}✓ Frontend 已启动 (localhost:3000)${NC}"
else
    echo -e "${RED}✗ Frontend 启动失败${NC}"
    cleanup
    exit 1
fi

echo ""
echo -e "${CYAN}========================================${NC}"
echo -e "${GREEN}  DeerFlow 已就绪！${NC}"
echo -e "${CYAN}========================================${NC}"
echo ""
echo -e "  🌐 应用地址: ${GREEN}http://localhost:3000${NC}"
echo -e "  📡 API 网关: ${GREEN}http://localhost:3000/api/*${NC}"
echo -e "  🤖 LangGraph: ${GREEN}http://localhost:3000/api/langgraph/*${NC}"
echo ""
echo -e "${YELLOW}日志实时输出中（支持 print/console.log）... 按 Ctrl+C 停止所有服务${NC}"
echo ""

# 等待所有后台进程
wait
