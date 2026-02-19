/**
 * Run `build` or `dev` with `SKIP_ENV_VALIDATION` to skip env validation. This is especially useful
 * for Docker builds.
 */
import "./src/env.js";

/** @type {import("next").NextConfig} */
const config = {
  devIndicators: false,
  async rewrites() {
    const langGraphBase =
      process.env.NEXT_PUBLIC_LANGGRAPH_BASE_URL ?? "http://localhost:2024";
    const gatewayBase =
      process.env.NEXT_PUBLIC_BACKEND_BASE_URL ?? "http://localhost:8001";
    return [
      {
        source: "/api/langgraph/:path*",
        destination: `${langGraphBase}/:path*`,
      },
      {
        source: "/api/:path*",
        destination: `${gatewayBase}/api/:path*`,
      },
    ];
  },
};

export default config;
