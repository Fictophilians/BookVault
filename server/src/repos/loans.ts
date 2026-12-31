import { prisma } from "../config/db.ts";
import type { LoanRepo } from "../routes/loans.ts";

export const prismaLoanRepo: LoanRepo = {
  async create(data) {
    return prisma.loan.create({ data });
  },

  async findById(id: string) {
    return prisma.loan.findUnique({ where: { id } });
  },

  async findActiveByBookAndUser(bookId: string, userId: string) {
    return prisma.loan.findFirst({
      where: { bookId, userId, returnedAt: null },
    });
  },

  async countActiveByUser(userId: string) {
    return prisma.loan.count({ where: { userId, returnedAt: null } });
  },

  async countActiveByBook(bookId: string) {
    return prisma.loan.count({ where: { bookId, returnedAt: null } });
  },

  async markReturned(id: string, returnedAt: Date, fineAmount: number) {
    return prisma.loan.update({
      where: { id },
      data: { returnedAt, fineAmount },
    });
  },

  async updateDueAt(id: string, dueAt: Date) {
    return prisma.loan.update({
      where: { id },
      data: { dueAt },
    });
  },

  async findAll(status: "all" | "active" | "overdue" | "returned", now: Date) {
    const where =
      status === "active"
        ? { returnedAt: null }
        : status === "overdue"
          ? { returnedAt: null, dueAt: { lt: now } }
          : status === "returned"
            ? { returnedAt: { not: null } }
            : undefined;
    return prisma.loan.findMany({
      ...(where ? { where } : {}),
      include: { book: true, user: true },
      orderBy: { dueAt: "asc" },
    });
  },

  async findByUser(userId: string) {
    return prisma.loan.findMany({
      where: { userId },
      include: { book: true },
      orderBy: { dueAt: "asc" },
    });
  },
};
