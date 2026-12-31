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

const updateNameSchema = z.object({
  name: z
    .string()
    .trim()
    .min(1, "Nama wajib diisi.")
    .max(80, "Nama maksimal 80 karakter."),
});

const changePasswordSchema = z.object({
  currentPassword: z.string().min(1, "Password saat ini wajib diisi."),
  newPassword: z.string().min(8, "Password baru minimal 8 karakter."),
});

function publicUser(user: User) {
  return {
    id: user.id,
    name: user.name,
    email: user.email,
    role: user.role,
    avatarUrl: user.avatarUrl,
  };
}

const MAX_AVATAR_BYTES = 300 * 1024;
// Base64 expands 3 bytes to 4 chars, plus the data URL prefix.
const MAX_AVATAR_DATA_URL_LENGTH = 410_000;
const avatarDataUrlSchema = z.object({
  avatar: z.string().min(1, "Foto wajib diisi."),
});
const AVATAR_DATA_URL_PATTERN = /^data:image\/(jpeg|png);base64,([A-Za-z0-9+/=]+)$/;

function hasExpectedImageMagic(mime: string, bytes: Buffer): boolean {
  if (mime === "jpeg") {
    return bytes.length >= 3 && bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff;
  }
  return (
    bytes.length >= 8 &&
    bytes[0] === 0x89 &&
    bytes[1] === 0x50 &&
    bytes[2] === 0x4e &&
    bytes[3] === 0x47 &&
    bytes[4] === 0x0d &&
    bytes[5] === 0x0a &&
    bytes[6] === 0x1a &&
    bytes[7] === 0x0a
  );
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

  router.put("/avatar", authLimiter, requireAuth(jwtSecret), async (req, res, next) => {
    try {
      const parsed = avatarDataUrlSchema.safeParse(req.body);
      if (!parsed.success) {
        res.status(400).json({ error: parsed.error.issues[0]?.message ?? "Data tidak valid." });
        return;
      }
      const { avatar } = parsed.data;
      if (avatar.length > MAX_AVATAR_DATA_URL_LENGTH) {
        res.status(413).json({ error: "Foto terlalu besar. Maksimal 300KB." });
        return;
      }
      const match = AVATAR_DATA_URL_PATTERN.exec(avatar);
      if (!match) {
        res.status(400).json({ error: "Format foto tidak valid. Gunakan JPG atau PNG." });
        return;
      }
      const bytes = Buffer.from(match[2] ?? "", "base64");
      if (bytes.length === 0 || bytes.length > MAX_AVATAR_BYTES || !hasExpectedImageMagic(match[1] ?? "", bytes)) {
        res.status(400).json({ error: "Format foto tidak valid. Gunakan JPG atau PNG." });
        return;
      }

      const current = req.user ? await repo.findById(req.user.id) : null;
      if (!current) {
        res.status(401).json({ error: "Token tidak valid atau kedaluwarsa." });
        return;
      }
      const updated = await repo.setAvatar(current.id, avatar);
      res.json({ user: publicUser(updated) });
    } catch (error) {
      next(error);
    }
  });

  router.delete("/avatar", authLimiter, requireAuth(jwtSecret), async (req, res, next) => {
    try {
      const current = req.user ? await repo.findById(req.user.id) : null;
      if (!current) {
        res.status(401).json({ error: "Token tidak valid atau kedaluwarsa." });
        return;
      }
      const updated = await repo.setAvatar(current.id, null);
      res.json({ user: publicUser(updated) });
    } catch (error) {
      next(error);
    }
  });

  router.patch("/me", authLimiter, requireAuth(jwtSecret), async (req, res, next) => {
    try {
      const parsed = updateNameSchema.safeParse(req.body);
      if (!parsed.success) {
        res.status(400).json({ error: parsed.error.issues[0]?.message ?? "Data tidak valid." });
        return;
      }
      const current = req.user ? await repo.findById(req.user.id) : null;
      if (!current) {
        res.status(401).json({ error: "Token tidak valid atau kedaluwarsa." });
        return;
      }
      const updated = await repo.updateName(current.id, parsed.data.name);
      res.json({ user: publicUser(updated) });
    } catch (error) {
      next(error);
    }
  });

  router.put("/password", authLimiter, requireAuth(jwtSecret), async (req, res, next) => {
    try {
      const parsed = changePasswordSchema.safeParse(req.body);
      if (!parsed.success) {
        res.status(400).json({ error: parsed.error.issues[0]?.message ?? "Data tidak valid." });
        return;
      }
      const { currentPassword, newPassword } = parsed.data;
      const current = req.user ? await repo.findById(req.user.id) : null;
      if (!current) {
        res.status(401).json({ error: "Token tidak valid atau kedaluwarsa." });
        return;
      }
      const valid = await verifyPassword(currentPassword, current.passwordHash);
      if (!valid) {
        res.status(401).json({ error: "Password saat ini salah." });
        return;
      }
      if (currentPassword === newPassword) {
        res.status(400).json({ error: "Password baru harus berbeda dari password saat ini." });
        return;
      }
      const newHash = await hashPassword(newPassword);
      await repo.updatePassword(current.id, newHash);
      res.json({ ok: true });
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
