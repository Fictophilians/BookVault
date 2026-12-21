import { Router } from "express";
import type { Book } from "@prisma/client";

export interface BookRepo {
  listBooks(search: string): Promise<Book[]>;
}

export function createBooksRouter(repo: BookRepo) {
  const router = Router();

  router.get("/", async (req, res, next) => {
    try {
      const rawSearch = typeof req.query.q === "string" ? req.query.q : "";
      const books = await repo.listBooks(rawSearch.trim());
      res.json({
        books: books.map((book) => ({
          ...book,
          // Loans arrive in a later slice; until then every copy is on the shelf.
          availableCopies: book.copiesTotal,
        })),
      });
    } catch (error) {
      next(error);
    }
  });

  return router;
}
