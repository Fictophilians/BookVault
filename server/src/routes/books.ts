import { Router } from "express";
import type { Book } from "@prisma/client";

export type BookWithAvailability = Book & { availableCopies: number };

export interface NewBook {
  title: string;
  author: string;
  genre: string;
  copiesTotal: number;
}

export interface PagedBooks {
  books: BookWithAvailability[];
  page: number;
  limit: number;
  total: number;
  totalPages: number;
}

export type BookSort = "title_asc" | "title_desc" | "available_desc" | "newest";

export interface BookFilter {
  genre?: string;
  availableOnly?: boolean;
  sort?: BookSort;
}

export interface BookRepo {
  listBooks(search: string, filter?: BookFilter): Promise<BookWithAvailability[]>;
  listBooksPaged(
    search: string,
    page: number,
    limit: number,
    filter?: BookFilter,
  ): Promise<PagedBooks>;
  listGenres(): Promise<string[]>;
  findById(id: string): Promise<Book | null>;
  create(data: NewBook): Promise<Book>;
  updateCopies(id: string, copiesTotal: number): Promise<Book>;
  updateBook(id: string, data: Partial<NewBook>): Promise<Book>;
  deleteBook(id: string): Promise<void>;
}

const DEFAULT_PAGE = 1;
const DEFAULT_LIMIT = 12;
const MAX_LIMIT = 50;

const VALID_SORTS = new Set<BookSort>([
  "title_asc",
  "title_desc",
  "available_desc",
  "newest",
]);

function parsePositiveInt(raw: unknown): number | null {
  if (typeof raw !== "string" || !/^\d+$/.test(raw)) return null;
  return Number(raw);
}

export function parseBookFilter(
  query: Record<string, unknown>,
): { filter: BookFilter } | { error: string } {
  const filter: BookFilter = {};

  if (query.genre !== undefined) {
    if (typeof query.genre !== "string") {
      return { error: "Parameter genre tidak valid." };
    }
    const genre = query.genre.trim();
    if (genre.length > 0) filter.genre = genre;
  }

  if (query.available !== undefined) {
    if (query.available === "true") {
      filter.availableOnly = true;
    } else if (query.available === "false") {
      filter.availableOnly = false;
    } else {
      return { error: "Parameter filter ketersediaan tidak valid." };
    }
  }

  if (query.sort !== undefined) {
    if (typeof query.sort !== "string" || !VALID_SORTS.has(query.sort as BookSort)) {
      return { error: "Parameter urutan tidak valid." };
    }
    filter.sort = query.sort as BookSort;
  }

  return { filter };
}

export function createBooksRouter(repo: BookRepo) {
  const router = Router();

  router.get("/genres", async (_req, res, next) => {
    try {
      const genres = await repo.listGenres();
      res.json({ genres });
    } catch (error) {
      next(error);
    }
  });

  router.get("/", async (req, res, next) => {
    try {
      const rawSearch = typeof req.query.q === "string" ? req.query.q : "";
      const search = rawSearch.trim();

      const parsedFilter = parseBookFilter(req.query as Record<string, unknown>);
      if ("error" in parsedFilter) {
        res.status(400).json({ error: parsedFilter.error });
        return;
      }
      const { filter } = parsedFilter;

      // Legacy unpaged mode (guest catalog): no page/limit params at all.
      if (req.query.page === undefined && req.query.limit === undefined) {
        const books = await repo.listBooks(search, filter);
        res.json({ books });
        return;
      }

      const page = req.query.page === undefined ? DEFAULT_PAGE : parsePositiveInt(req.query.page);
      const limit = req.query.limit === undefined ? DEFAULT_LIMIT : parsePositiveInt(req.query.limit);
      if (page === null || page < 1 || limit === null || limit < 1 || limit > MAX_LIMIT) {
        res.status(400).json({ error: "Parameter halaman tidak valid." });
        return;
      }

      const paged = await repo.listBooksPaged(search, page, limit, filter);
      res.json(paged);
    } catch (error) {
      next(error);
    }
  });

  return router;
}
