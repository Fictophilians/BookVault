import { prisma } from "../config/db.ts";
import type { BookRepo } from "../routes/books.ts";

export const prismaBookRepo: BookRepo = {
  async listBooks(search: string) {
    const books = await prisma.book.findMany({
      ...(search
        ? {
            where: {
              OR: [
                { title: { contains: search, mode: "insensitive" } },
                { author: { contains: search, mode: "insensitive" } },
              ],
            },
          }
        : {}),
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
