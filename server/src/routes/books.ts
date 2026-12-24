import { Router } from "express";
import type { Book } from "@prisma/client";

export type BookWithAvailability = Book & { availableCopies: number };

export interface NewBook {
  title: string;
  author: string;
  genre: string;
  copiesTotal: number;
}

export interface BookRepo {
  listBooks(search: string): Promise<BookWithAvailability[]>;
  findById(id: string): Promise<Book | null>;
  create(data: NewBook): Promise<Book>;
  updateCopies(id: string, copiesTotal: number): Promise<Book>;
}

export function createBooksRouter(repo: BookRepo) {
  const router = Router();

  router.get("/", async (req, res, next) => {
    try {
      const rawSearch = typeof req.query.q === "string" ? req.query.q : "";
      const books = await repo.listBooks(rawSearch.trim());
      res.json({ books });
    } catch (error) {
      next(error);
    }
  });

  return router;
}
