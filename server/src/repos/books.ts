import { prisma } from "../config/db.ts";
import type { BookRepo } from "../routes/books.ts";

function searchWhere(search: string) {
  return search
    ? {
        OR: [
          { title: { contains: search, mode: "insensitive" as const } },
          { author: { contains: search, mode: "insensitive" as const } },
        ],
      }
    : {};
}

export const prismaBookRepo: BookRepo = {
  async listBooksPaged(search: string, page: number, limit: number) {
    const where = searchWhere(search);
    const [total, books] = await prisma.$transaction([
      prisma.book.count({ where }),
      prisma.book.findMany({
        where,
        orderBy: { title: "asc" },
        skip: (page - 1) * limit,
        take: limit,
      }),
    ]);

    if (books.length === 0) {
      return { books: [], page, limit, total, totalPages: Math.ceil(total / limit) };
    }

    const groups = await prisma.loan.groupBy({
      by: ["bookId"],
      where: {
        returnedAt: null,
        bookId: { in: books.map((book) => book.id) },
      },
      _count: { _all: true },
    });
    const activeByBook = new Map(groups.map((group) => [group.bookId, group._count._all]));

    return {
      books: books.map((book) => ({
        ...book,
        availableCopies: Math.max(book.copiesTotal - (activeByBook.get(book.id) ?? 0), 0),
      })),
      page,
      limit,
      total,
      totalPages: Math.ceil(total / limit),
    };
  },

  async listBooks(search: string) {
    const books = await prisma.book.findMany({
      where: searchWhere(search),
      orderBy: { title: "asc" },
    });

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
};
