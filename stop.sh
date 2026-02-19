#!/bin/bash

# DeerFlow 停止脚本
# 停止所有前后端服务

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo -e "${YELLOW}正在停止 DeerFlow 服务...${NC}"
echo ""

# 停止 LangGraph
if pkill -f "langgraph dev" 2>/dev/null; then
    echo -e "${GREEN}✓ LangGraph 已停止${NC}"
else
    echo -e "${YELLOW}  LangGraph 未运行${NC}"
fi

# 停止 Gateway
if pkill -f "uvicorn src.gateway.app:app" 2>/dev/null; then
    echo -e "${GREEN}✓ Gateway API 已停止${NC}"
else
    echo -e "${YELLOW}  Gateway API 未运行${NC}"
fi

# 停止 Frontend
if pkill -f "next dev" 2>/dev/null; then
    echo -e "${GREEN}✓ Frontend 已停止${NC}"
else
    echo -e "${YELLOW}  Frontend 未运行${NC}"
fi

# 等待进程完全退出
sleep 1

# 强制杀死残留进程
pkill -9 -f "langgraph dev" 2>/dev/null || true
pkill -9 -f "uvicorn src.gateway.app:app" 2>/dev/null || true
pkill -9 -f "next dev" 2>/dev/null || true

# 清理 sandbox 容器
if [ -f "./scripts/cleanup-containers.sh" ]; then
    echo ""
    echo -e "${YELLOW}清理 Sandbox 容器...${NC}"
    ./scripts/cleanup-containers.sh deer-flow-sandbox 2>/dev/null || true
fi

# 清理 PID 文件
rm -f /tmp/deer-flow-langgraph.pid
rm -f /tmp/deer-flow-gateway.pid
rm -f /tmp/deer-flow-frontend.pid

echo ""
echo -e "${GREEN}✓ 所有服务已停止${NC}"
