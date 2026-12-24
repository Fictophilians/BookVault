import { Router } from "express";
import { requireAuth, requireRole } from "../middleware/auth.ts";
import { computeFineAmount, type AdminLoanStatus, type LoanRepo } from "./loans.ts";

const VALID_STATUSES: AdminLoanStatus[] = ["all", "active", "overdue", "returned"];

export function createAdminRouter(deps: {
  loans: LoanRepo;
  jwtSecret: string;
  now?: () => Date;
}) {
  const router = Router();
  const now = deps.now ?? (() => new Date());

  router.use(requireAuth(deps.jwtSecret), requireRole("ADMIN"));

  router.get("/loans", async (req, res, next) => {
    try {
      const rawStatus = typeof req.query.status === "string" ? req.query.status : "all";
      const status = (VALID_STATUSES as string[]).includes(rawStatus)
        ? (rawStatus as AdminLoanStatus)
        : "all";
      const loans = await deps.loans.findAll(status, now());
      res.json({ loans });
    } catch (error) {
      next(error);
    }
  });

  router.post("/loans/:id/return", async (req, res, next) => {
    try {
      const loan = await deps.loans.findById(req.params.id!);
      if (!loan) {
        res.status(404).json({ error: "Pinjaman tidak ditemukan." });
        return;
      }
      if (loan.returnedAt) {
        res.status(409).json({ error: "Buku ini sudah dikembalikan." });
        return;
      }

      const returnedAt = now();
      const fineAmount = computeFineAmount(loan.dueAt, returnedAt);
      const updated = await deps.loans.markReturned(loan.id, returnedAt, fineAmount);
      res.json({ loan: updated });
    } catch (error) {
      next(error);
    }
  });

  return router;
}

export { computeFineAmount };
