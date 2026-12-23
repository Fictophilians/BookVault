import type { NextFunction, Request, Response } from "express";
import jwt from "jsonwebtoken";

export interface AuthUser {
  id: string;
  email: string;
  role: string;
}

declare global {
  namespace Express {
    interface Request {
      user?: AuthUser;
    }
  }
}

export function signAuthToken(user: AuthUser, secret: string): string {
  return jwt.sign({ email: user.email, role: user.role }, secret, {
    subject: user.id,
    expiresIn: "7d",
  } as jwt.SignOptions);
}

export function requireAuth(secret: string) {
  return (req: Request, res: Response, next: NextFunction) => {
    const header = req.header("Authorization") ?? "";
    const [scheme, token] = header.split(" ");
    if (scheme !== "Bearer" || !token) {
      res.status(401).json({ error: "Token tidak ditemukan." });
      return;
    }
    try {
      const payload = jwt.verify(token, secret) as jwt.JwtPayload;
      if (typeof payload.sub !== "string") throw new Error("invalid subject");
      req.user = {
        id: payload.sub,
        email: typeof payload.email === "string" ? payload.email : "",
        role: typeof payload.role === "string" ? payload.role : "STUDENT",
      };
      next();
    } catch {
      res.status(401).json({ error: "Token tidak valid atau kedaluwarsa." });
    }
  };
}

export function requireRole(...roles: string[]) {
  return (req: Request, res: Response, next: NextFunction) => {
    if (!req.user) {
      res.status(401).json({ error: "Token tidak ditemukan." });
      return;
    }
    if (!roles.includes(req.user.role)) {
      res.status(403).json({ error: "Akses ditolak." });
      return;
    }
    next();
  };
}
