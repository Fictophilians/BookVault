import { prisma } from "../config/db.ts";
import type { BookRepo } from "../routes/books.ts";

export const prismaBookRepo: BookRepo = {
  async listBooks(search: string) {
    return prisma.book.findMany({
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
  },
};
