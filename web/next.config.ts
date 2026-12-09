import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // The app persists to a local JSON file and must render fresh data on
  // every request, so the classic caching model with per-route
  // `dynamic = "force-dynamic"` is used instead of Cache Components.
  cacheComponents: false,
};

export default nextConfig;