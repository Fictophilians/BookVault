import { prisma } from "../config/db.js";
import type { BookRepo } from "../routes/books.js";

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
