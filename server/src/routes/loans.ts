import { Router } from "express";
import { z } from "zod";
import type { Book, Loan, User } from "@prisma/client";
import { requireAuth } from "../middleware/auth.ts";
import type { BookRepo } from "./books.ts";

export type LoanWithBook = Loan & { book: Book };

export type LoanWithBookAndUser = Loan & { book: Book; user: User };

export type AdminLoanStatus = "all" | "active" | "overdue" | "returned";

export interface LoanRepo {
  create(data: { bookId: string; userId: string; dueAt: Date }): Promise<Loan>;
  findById(id: string): Promise<Loan | null>;
  findActiveByBookAndUser(bookId: string, userId: string): Promise<Loan | null>;
  countActiveByUser(userId: string): Promise<number>;
  countActiveByBook(bookId: string): Promise<number>;
  markReturned(id: string, returnedAt: Date, fineAmount: number): Promise<Loan>;
  updateDueAt(id: string, dueAt: Date): Promise<Loan>;
  findByUser(userId: string): Promise<LoanWithBook[]>;
  findAll(status: AdminLoanStatus, now: Date): Promise<LoanWithBookAndUser[]>;
}

export const MAX_ACTIVE_LOANS = 3;
export const LOAN_DURATION_DAYS = 7;
export const RENEW_DURATION_DAYS = 7;
export const MAX_TOTAL_LOAN_DAYS = LOAN_DURATION_DAYS + RENEW_DURATION_DAYS;
export const FINE_PER_DAY_RUPIAH = 1000;

const DAY_MS = 24 * 60 * 60 * 1000;
const RENEW_TOLERANCE_MS = 60 * 1000;

export function isLoanRenewed(loan: Pick<Loan, "borrowedAt" | "dueAt">): boolean {
  return loan.dueAt.getTime() - loan.borrowedAt.getTime() >= MAX_TOTAL_LOAN_DAYS * DAY_MS - RENEW_TOLERANCE_MS;
}

/** Fine in rupiah for a return: Rp1.000 per started day past the due date. */
export function computeFineAmount(dueAt: Date, returnedAt: Date): number {
  if (returnedAt.getTime() <= dueAt.getTime()) return 0;
  const lateDays = Math.ceil((returnedAt.getTime() - dueAt.getTime()) / DAY_MS);
  return lateDays * FINE_PER_DAY_RUPIAH;
}

const borrowSchema = z.object({
  bookId: z.string().min(1, "bookId wajib diisi."),
});

export function createLoansRouter(deps: {
  loans: LoanRepo;
  books: BookRepo;
  jwtSecret: string;
  now?: () => Date;
}) {
  const router = Router();
  const now = deps.now ?? (() => new Date());

  router.use(requireAuth(deps.jwtSecret));

  router.post("/", async (req, res, next) => {
    try {
      const parsed = borrowSchema.safeParse(req.body);
      if (!parsed.success) {
        res.status(400).json({ error: parsed.error.issues[0]?.message ?? "Data tidak valid." });
        return;
      }
      const userId = req.user!.id;
      const { bookId } = parsed.data;

      const book = await deps.books.findById(bookId);
      if (!book) {
        res.status(404).json({ error: "Buku tidak ditemukan." });
        return;
      }

      const duplicate = await deps.loans.findActiveByBookAndUser(bookId, userId);
      if (duplicate) {
        res.status(409).json({ error: "Kamu sudah meminjam buku ini." });
        return;
      }

      const activeForBook = await deps.loans.countActiveByBook(bookId);
      if (activeForBook >= book.copiesTotal) {
        res.status(409).json({ error: "Semua salinan sedang dipinjam." });
        return;
      }

      const activeForUser = await deps.loans.countActiveByUser(userId);
      if (activeForUser >= MAX_ACTIVE_LOANS) {
        res.status(409).json({ error: `Batasan ${MAX_ACTIVE_LOANS} pinjaman aktif sudah tercapai.` });
        return;
      }

      const dueAt = new Date(now().getTime() + LOAN_DURATION_DAYS * DAY_MS);
      const loan = await deps.loans.create({ bookId, userId, dueAt });
      res.status(201).json({ loan });
    } catch (error) {
      next(error);
    }
  });

  router.post("/:id/return", async (req, res, next) => {
    try {
      const loan = await deps.loans.findById(req.params.id!);
      if (!loan || loan.userId !== req.user!.id) {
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

  router.post("/:id/renew", async (req, res, next) => {
    try {
      const loan = await deps.loans.findById(req.params.id!);
      if (!loan || loan.userId !== req.user!.id) {
        res.status(404).json({ error: "Pinjaman tidak ditemukan." });
        return;
      }
      if (loan.returnedAt) {
        res.status(409).json({ error: "Buku ini sudah dikembalikan." });
        return;
      }
      if (now().getTime() > loan.dueAt.getTime()) {
        res.status(409).json({ error: "Pinjaman yang sudah terlambat tidak bisa diperpanjang." });
        return;
      }
      if (isLoanRenewed(loan)) {
        res.status(409).json({ error: "Pinjaman sudah pernah diperpanjang (maksimal 1 kali)." });
        return;
      }

      const newDueAt = new Date(loan.dueAt.getTime() + RENEW_DURATION_DAYS * DAY_MS);
      const updated = await deps.loans.updateDueAt(loan.id, newDueAt);
      res.json({ loan: updated });
    } catch (error) {
      next(error);
    }
  });

  router.get("/me", async (req, res, next) => {
    try {
      const loans = await deps.loans.findByUser(req.user!.id);
      res.json({ loans });
    } catch (error) {
      next(error);
    }
  });

  return router;
}
