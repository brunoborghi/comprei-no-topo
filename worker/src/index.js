import { createLimiter, handle } from "./logic.js";

// Cloudflare may reuse an isolate across requests. Keep the limiter at module
// scope instead of creating a fresh bucket map for every request. This is an
// isolate-local safeguard; it is not a globally coordinated rate limiter.
const limiter = createLimiter();

export default {
  fetch(request, env, ctx) {
    const cache = typeof caches !== "undefined" ? caches.default : null;
    return handle(request, env, { ctx, limiter, cache });
  },
};
