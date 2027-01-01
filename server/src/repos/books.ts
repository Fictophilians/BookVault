import type { Book, Prisma } from "@prisma/client";
import { prisma } from "../config/db.ts";
import type {
  BookFilter,
  BookRepo,
  BookSort,
  BookWithAvailability,
} from "../routes/books.ts";

function buildBookWhere(search: string, filter?: BookFilter): Prisma.BookWhereInput {
  const clauses: Prisma.BookWhereInput[] = [];
  if (search) {
    clauses.push({
      OR: [
        { title: { contains: search, mode: "insensitive" } },
        { author: { contains: search, mode: "insensitive" } },
      ],
    });
  }
  if (filter?.genre) {
    clauses.push({
      genre: { equals: filter.genre, mode: "insensitive" },
    });
  }
  if (clauses.length === 0) return {};
  if (clauses.length === 1) return clauses[0]!;
  return { AND: clauses };
}

function buildOrderBy(sort: BookSort): Prisma.BookOrderByWithRelationInput[] {
  switch (sort) {
    case "title_desc":
      return [{ title: "desc" }];
    case "newest":
      return [{ createdAt: "desc" }, { title: "asc" }];
    case "title_asc":
    case "available_desc":
    default:
      return [{ title: "asc" }];
  }
}

function sortWithAvailability(
  books: BookWithAvailability[],
  sort: BookSort,
): BookWithAvailability[] {
  const copy = [...books];
  switch (sort) {
    case "title_desc":
      return copy.sort((a, b) => b.title.localeCompare(a.title));
    case "available_desc":
      return copy.sort(
        (a, b) => b.availableCopies - a.availableCopies || a.title.localeCompare(b.title),
      );
    case "newest":
      return copy.sort(
        (a, b) =>
          b.createdAt.getTime() - a.createdAt.getTime() || a.title.localeCompare(b.title),
      );
    case "title_asc":
    default:
      return copy.sort((a, b) => a.title.localeCompare(b.title));
  }
}

async function attachAvailability(books: Book[]): Promise<BookWithAvailability[]> {
  if (books.length === 0) return [];
  const groups = await prisma.loan.groupBy({
    by: ["bookId"],
    where: {
      returnedAt: null,
      bookId: { in: books.map((book) => book.id) },
    },
    _count: { _all: true },
  });
  const activeByBook = new Map(groups.map((group) => [group.bookId, group._count._all]));

  return books.map((book) => ({
    ...book,
    availableCopies: Math.max(book.copiesTotal - (activeByBook.get(book.id) ?? 0), 0),
  }));
}

export const prismaBookRepo: BookRepo = {
  async listBooksPaged(
    search: string,
    page: number,
    limit: number,
    filter?: BookFilter,
  ) {
    const where = buildBookWhere(search, filter);
    const sort = filter?.sort ?? "title_asc";
    const needsFullAvailability =
      Boolean(filter?.availableOnly) || sort === "available_desc";

    if (needsFullAvailability) {
      const allBooks = await prisma.book.findMany({ where });
      let enriched = await attachAvailability(allBooks);
      if (filter?.availableOnly) {
        enriched = enriched.filter((book) => book.availableCopies > 0);
      }
      enriched = sortWithAvailability(enriched, sort);
      const total = enriched.length;
      const start = (page - 1) * limit;
      return {
        books: enriched.slice(start, start + limit),
        page,
        limit,
        total,
        totalPages: Math.ceil(total / limit),
      };
    }

    const [total, books] = await prisma.$transaction([
      prisma.book.count({ where }),
      prisma.book.findMany({
        where,
        orderBy: buildOrderBy(sort),
        skip: (page - 1) * limit,
        take: limit,
      }),
    ]);

    return {
      books: await attachAvailability(books),
      page,
      limit,
      total,
      totalPages: Math.ceil(total / limit),
    };
  },

  async listBooks(search: string, filter?: BookFilter) {
    const where = buildBookWhere(search, filter);
    const sort = filter?.sort ?? "title_asc";
    const books = await prisma.book.findMany({
      where,
      orderBy: buildOrderBy(sort),
    });

    let enriched = await attachAvailability(books);
    if (filter?.availableOnly) {
      enriched = enriched.filter((book) => book.availableCopies > 0);
    }
    if (sort === "available_desc") {
      enriched = sortWithAvailability(enriched, sort);
    }
    return enriched;
  },

  async listGenres() {
    const rows = await prisma.book.findMany({
      select: { genre: true },
      distinct: ["genre"],
      orderBy: { genre: "asc" },
    });
    return rows.map((row) => row.genre);
  },

  async findById(id: string) {
    return prisma.book.findUnique({ where: { id } });
  },

  async create(data) {
    return prisma.book.create({ data });
  },

  async updateCopies(id: string, copiesTotal: number) {
    return prisma.book.update({ where: { id }, data: { copiesTotal } });
  },

  async updateBook(id, data) {
    return prisma.book.update({ where: { id }, data });
  },

  async deleteBook(id: string) {
    await prisma.book.delete({ where: { id } });
  },
};
