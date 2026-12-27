import express from "express";
import { createAuthRouter } from "./routes/auth.ts";
import { createAdminRouter } from "./routes/admin.ts";
import { createBooksRouter } from "./routes/books.ts";
import { createLoansRouter } from "./routes/loans.ts";
import { prismaBookRepo } from "./repos/books.ts";
import { prismaLoanRepo } from "./repos/loans.ts";
import { prismaUserRepo } from "./repos/users.ts";
import { prisma } from "./config/db.ts";

const app = express();
const port = Number(process.env.PORT ?? 4000);

const jwtSecret = process.env.JWT_SECRET;
if (!jwtSecret && process.env.NODE_ENV === "production") {
  throw new Error("JWT_SECRET wajib diisi di production.");
}

// 512kb room for base64 avatar data URLs on top of normal JSON payloads.
app.use(express.json({ limit: "512kb" }));

app.get("/api/health", async (_req, res) => {
  try {
    await prisma.$queryRaw`SELECT 1`;
    res.json({ ok: true, db: "up", service: "bookvault" });
  } catch (error) {
    console.error(error);
    res.status(503).json({ ok: false, db: "down", service: "bookvault" });
  }
});

app.use("/api/books", createBooksRouter(prismaBookRepo));
const authSecret = jwtSecret ?? "dev-only-secret-change-me";
app.use("/api/auth", createAuthRouter(prismaUserRepo, { jwtSecret: authSecret }));
app.use(
  "/api/loans",
  createLoansRouter({ loans: prismaLoanRepo, books: prismaBookRepo, jwtSecret: authSecret }),
);
app.use(
  "/api/admin",
  createAdminRouter({ loans: prismaLoanRepo, books: prismaBookRepo, jwtSecret: authSecret }),
);

app.use(
  (
    err: unknown,
    _req: express.Request,
    res: express.Response,
    _next: express.NextFunction,
  ) => {
    const errType =
      typeof err === "object" && err !== null && "type" in err
        ? (err as { type?: unknown }).type
        : undefined;
    if (errType === "entity.too.large") {
      res.status(413).json({ error: "Payload terlalu besar." });
      return;
    }
    if (errType === "entity.parse.failed") {
      res.status(400).json({ error: "Format JSON tidak valid." });
      return;
    }
    console.error(err);
    res.status(500).json({ error: "Internal server error" });
  },
);

if (process.env.NODE_ENV !== "test") {
  app.listen(port, () => {
    console.log(`bookvault server listening on http://localhost:${port}`);
  });
}

export default app;
