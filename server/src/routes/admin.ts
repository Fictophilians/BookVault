import { Router } from "express";
import { z } from "zod";
import { requireAuth, requireRole } from "../middleware/auth.ts";
import { computeFineAmount, type AdminLoanStatus, type LoanRepo } from "./loans.ts";
import type { BookRepo } from "./books.ts";

const updateBookSchema = z
  .object({
    title: z.string().trim().min(1, "Judul wajib diisi.").optional(),
    author: z.string().trim().min(1, "Penulis wajib diisi.").optional(),
    genre: z.string().trim().min(1, "Genre wajib diisi.").optional(),
    copiesTotal: z.number().int().min(0, "Jumlah salinan tidak boleh negatif.").optional(),
  })
  .refine(
    (data) =>
      data.title !== undefined ||
      data.author !== undefined ||
      data.genre !== undefined ||
      data.copiesTotal !== undefined,
    { message: "Tidak ada data buku yang diubah." },
  );

const createBookSchema = z.object({
  title: z.string().trim().min(1, "Judul wajib diisi."),
  author: z.string().trim().min(1, "Penulis wajib diisi."),
  genre: z.string().trim().min(1, "Genre wajib diisi."),
  copiesTotal: z.number().int().min(1, "Jumlah salinan minimal 1."),
});

const VALID_STATUSES: AdminLoanStatus[] = ["all", "active", "overdue", "returned"];

function isUniqueViolation(error: unknown): boolean {
  return (
    typeof error === "object" &&
    error !== null &&
    "code" in error &&
    (error as { code?: unknown }).code === "P2002"
  );
}

function isForeignKeyViolation(error: unknown): boolean {
  return (
    typeof error === "object" &&
    error !== null &&
    "code" in error &&
    (error as { code?: unknown }).code === "P2003"
  );
}

export function createAdminRouter(deps: {
  loans: LoanRepo;
  books: BookRepo;
  jwtSecret: string;
  now?: () => Date;
}) {
  const router = Router();
  const now = deps.now ?? (() => new Date());

  router.use(requireAuth(deps.jwtSecret), requireRole("ADMIN"));

  router.get("/stats", async (_req, res, next) => {
    try {
      const current = now();
      const [books, loans] = await Promise.all([
        deps.books.listBooks(""),
        deps.loans.findAll("all", current),
      ]);
      const totalBooks = books.length;
      const totalCopies = books.reduce((sum, book) => sum + book.copiesTotal, 0);
      const availableCopies = books.reduce((sum, book) => sum + book.availableCopies, 0);
      let activeLoans = 0;
      let overdueLoans = 0;
      let totalFines = 0;
      for (const loan of loans) {
        if (loan.returnedAt === null) {
          activeLoans += 1;
          if (loan.dueAt.getTime() < current.getTime()) overdueLoans += 1;
        } else {
          totalFines += loan.fineAmount ?? 0;
        }
      }
      res.json({
        stats: {
          totalBooks,
          totalCopies,
          availableCopies,
          activeLoans,
          overdueLoans,
          totalFines,
        },
      });
    } catch (error) {
      next(error);
    }
  });

  router.post("/books", async (req, res, next) => {
    try {
      const parsed = createBookSchema.safeParse(req.body);
      if (!parsed.success) {
        res.status(400).json({ error: parsed.error.issues[0]?.message ?? "Data tidak valid." });
        return;
      }
      try {
        const book = await deps.books.create(parsed.data);
        res.status(201).json({ book: { ...book, availableCopies: book.copiesTotal } });
      } catch (error) {
        if (isUniqueViolation(error)) {
          res.status(409).json({ error: "Judul buku sudah ada." });
          return;
        }
        throw error;
      }
    } catch (error) {
      next(error);
    }
  });

  router.patch("/books/:id", async (req, res, next) => {
    try {
      const parsed = updateBookSchema.safeParse(req.body);
      if (!parsed.success) {
        res.status(400).json({ error: parsed.error.issues[0]?.message ?? "Data tidak valid." });
        return;
      }
      const book = await deps.books.findById(req.params.id!);
      if (!book) {
        res.status(404).json({ error: "Buku tidak ditemukan." });
        return;
      }

      const activeLoans = await deps.loans.countActiveByBook(book.id);
      if (parsed.data.copiesTotal !== undefined && parsed.data.copiesTotal < activeLoans) {
        res.status(409).json({
          error: `Jumlah salinan tidak boleh kurang dari ${activeLoans} pinjaman aktif.`,
        });
        return;
      }

      const updateData: {
        title?: string;
        author?: string;
        genre?: string;
        copiesTotal?: number;
      } = {};
      if (parsed.data.title !== undefined) updateData.title = parsed.data.title;
      if (parsed.data.author !== undefined) updateData.author = parsed.data.author;
      if (parsed.data.genre !== undefined) updateData.genre = parsed.data.genre;
      if (parsed.data.copiesTotal !== undefined) {
        updateData.copiesTotal = parsed.data.copiesTotal;
      }

      try {
        const updated = await deps.books.updateBook(book.id, updateData);
        res.json({ book: { ...updated, availableCopies: updated.copiesTotal - activeLoans } });
      } catch (error) {
        if (isUniqueViolation(error)) {
          res.status(409).json({ error: "Judul buku sudah ada." });
          return;
        }
        throw error;
      }
    } catch (error) {
      next(error);
    }
  });

  router.delete("/books/:id", async (req, res, next) => {
    try {
      const book = await deps.books.findById(req.params.id!);
      if (!book) {
        res.status(404).json({ error: "Buku tidak ditemukan." });
        return;
      }

      const activeLoans = await deps.loans.countActiveByBook(book.id);
      if (activeLoans > 0) {
        res.status(409).json({
          error: `Buku tidak bisa dihapus karena masih ada ${activeLoans} pinjaman aktif.`,
        });
        return;
      }

      try {
        await deps.books.deleteBook(book.id);
        res.json({ ok: true, id: book.id });
      } catch (error) {
        if (isForeignKeyViolation(error)) {
          res.status(409).json({
            error:
              "Buku tidak bisa dihapus karena sudah memiliki riwayat pinjaman. Ubah stok ke 0 untuk menyembunyikannya.",
          });
          return;
        }
        throw error;
      }
    } catch (error) {
      next(error);
    }
  });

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
