import { Router } from "express";
import { z } from "zod";
import type { User } from "@prisma/client";
import { hashPassword, verifyPassword } from "../lib/password.ts";
import { requireAuth, signAuthToken } from "../middleware/auth.ts";
import { createRateLimiter } from "../middleware/rateLimit.ts";
import type { UserRepo } from "../repos/users.ts";

const registerSchema = z.object({
  name: z.string().trim().min(1, "Nama wajib diisi."),
  email: z.string().trim().toLowerCase().pipe(z.email("Format email tidak valid.")),
  password: z.string().min(8, "Password minimal 8 karakter."),
});

const loginSchema = z.object({
  email: z.string().trim().toLowerCase().pipe(z.email("Format email tidak valid.")),
  password: z.string().min(1, "Password wajib diisi."),
});

function publicUser(user: User) {
  return { id: user.id, name: user.name, email: user.email, role: user.role };
}

function isUniqueViolation(error: unknown): boolean {
  return (
    typeof error === "object" &&
    error !== null &&
    "code" in error &&
    (error as { code?: unknown }).code === "P2002"
  );
}

export function createAuthRouter(
  repo: UserRepo,
  options: { jwtSecret: string; rateLimit?: { limit?: number; windowMs?: number } },
) {
  const router = Router();
  const { jwtSecret } = options;
  const authLimiter = createRateLimiter(options.rateLimit);

  router.post("/register", authLimiter, async (req, res, next) => {
    try {
      const parsed = registerSchema.safeParse(req.body);
      if (!parsed.success) {
        res.status(400).json({ error: parsed.error.issues[0]?.message ?? "Data tidak valid." });
        return;
      }
      const { name, email, password } = parsed.data;

      const existing = await repo.findByEmail(email);
      if (existing) {
        res.status(409).json({ error: "Email sudah terdaftar." });
        return;
      }

      const passwordHash = await hashPassword(password);
      let user: User;
      try {
        user = await repo.create({ name, email, passwordHash });
      } catch (error) {
        if (isUniqueViolation(error)) {
          res.status(409).json({ error: "Email sudah terdaftar." });
          return;
        }
        throw error;
      }

      res.status(201).json({ user: publicUser(user), token: signAuthToken(user, jwtSecret) });
    } catch (error) {
      next(error);
    }
  });

  router.post("/login", authLimiter, async (req, res, next) => {
    try {
      const parsed = loginSchema.safeParse(req.body);
      if (!parsed.success) {
        res.status(400).json({ error: parsed.error.issues[0]?.message ?? "Data tidak valid." });
        return;
      }
      const { email, password } = parsed.data;

      const user = await repo.findByEmail(email);
      const valid = user ? await verifyPassword(password, user.passwordHash) : false;
      if (!user || !valid) {
        res.status(401).json({ error: "Email atau password salah." });
        return;
      }

      res.json({ user: publicUser(user), token: signAuthToken(user, jwtSecret) });
    } catch (error) {
      next(error);
    }
  });

  router.get("/me", requireAuth(jwtSecret), async (req, res, next) => {
    try {
      const user = req.user ? await repo.findById(req.user.id) : null;
      if (!user) {
        res.status(401).json({ error: "Token tidak valid atau kedaluwarsa." });
        return;
      }
      res.json({ user: publicUser(user) });
    } catch (error) {
      next(error);
    }
  });

  return router;
}
