import type { NextFunction, Request, Response } from "express";

interface RateLimiterOptions {
  limit?: number;
  windowMs?: number;
}

/**
 * Fixed-window limiter per client IP. In-memory per instance: good enough
 * to slow naive credential stuffing on a solo portfolio backend.
 */
export function createRateLimiter(options: RateLimiterOptions = {}) {
  const limit = options.limit ?? 20;
  const windowMs = options.windowMs ?? 15 * 60 * 1000;
  const hits = new Map<string, { count: number; resetAt: number }>();

  return (req: Request, res: Response, next: NextFunction) => {
    const now = Date.now();
    const key = req.ip ?? "unknown";
    const entry = hits.get(key);

    if (!entry || entry.resetAt <= now) {
      hits.set(key, { count: 1, resetAt: now + windowMs });
      next();
      return;
    }

    entry.count += 1;
    if (entry.count > limit) {
      res.setHeader("Retry-After", String(Math.ceil((entry.resetAt - now) / 1000)));
      res.status(429).json({ error: "Terlalu banyak percobaan. Coba lagi nanti." });
      return;
    }
    next();
  };
}
