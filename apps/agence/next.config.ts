import type { NextConfig } from "next";
import { securityHeadersForApp } from "@eguardimmo/config/next/security-headers";

const STRIPE = {
  scripts: ["https://js.stripe.com", "https://*.js.stripe.com", "https://checkout.stripe.com"],
  frames: ["https://js.stripe.com", "https://*.js.stripe.com", "https://checkout.stripe.com", "https://hooks.stripe.com"],
  connect: ["https://api.stripe.com", "https://checkout.stripe.com"],
  images: ["https://*.stripe.com"],
};

const nextConfig: NextConfig = {
  poweredByHeader: false,
  reactStrictMode: true,
  // Le build est en lecture seule sur le serveur : le cache ISR reste en mémoire.
  experimental: { isrFlushToDisk: false },
  cacheComponents: true,
  partialPrefetching: true,
  transpilePackages: ["@eguardimmo/ui", "@eguardimmo/tokens", "@eguardimmo/config", "@eguardimmo/gestion", "@eguardimmo/messagerie", "@eguardimmo/shell"],
  turbopack: {
    rules: {
      "*.css": {
        loaders: ["@tailwindcss/turbopack"],
        as: "*.css",
      },
    },
  },
  headers: securityHeadersForApp({
    connectOrigins: [process.env.NEXT_PUBLIC_API_URL, ...STRIPE.connect],
    frameSources: ["blob:", ...STRIPE.frames],
    scriptOrigins: STRIPE.scripts,
    imageSources: STRIPE.images,
  }),
};

export default nextConfig;
