import assert from "node:assert/strict";
import { afterEach, beforeEach, describe, it } from "node:test";
import express from "express";
import type { Book, Loan } from "@prisma/client";
import { createLoansRouter, type LoanRepo, type LoanWithBook } from "./loans.ts";
import type { BookRepo } from "./books.ts";
import { signAuthToken } from "../middleware/auth.ts";

const SECRET = "test-secret";
const T0 = new Date("2026-12-20T08:00:00Z");
const DAY_MS = 24 * 60 * 60 * 1000;

let nowValue = new Date(T0);

function makeBook(id: string, copiesTotal: number): Book {
  const now = new Date("2026-12-01T00:00:00Z");
  return {
    id,
    title: `Book ${id}`,
    author: "Author",
    genre: "Novel",
    copiesTotal,
    createdAt: now,
    updatedAt: now,
  };
}

const books: Book[] = [
  makeBook("book-1", 1),
  makeBook("book-2", 2),
  makeBook("book-3", 1),
  makeBook("book-4", 1),
  makeBook("book-5", 1),
];

const fakeBooks: BookRepo = {
  async listBooks() {
    return books.map((book) => ({ ...book, availableCopies: book.copiesTotal }));
  },
  async listBooksPaged(_search, page, limit) {
    const all = books.map((book) => ({ ...book, availableCopies: book.copiesTotal }));
    const start = (page - 1) * limit;
    return {
      books: all.slice(start, start + limit),
      page,
      limit,
      total: all.length,
      totalPages: Math.ceil(all.length / limit),
    };
  },
  async listGenres() {
    return [...new Set(books.map((book) => book.genre))].sort((a, b) =>
      a.localeCompare(b),
    );
  },
  async findById(id: string) {
    return books.find((book) => book.id === id) ?? null;
  },
  async create() {
    throw new Error("not used in loan tests");
  },
  async updateCopies() {
    throw new Error("not used in loan tests");
  },
  async updateBook() {
    throw new Error("not used in loan tests");
  },
  async deleteBook() {
    throw new Error("not used in loan tests");
  },
};

class FakeLoanRepo implements LoanRepo {
  loans: Loan[] = [];
  counter = 0;

  async create(data: { bookId: string; userId: string; dueAt: Date }): Promise<Loan> {
    this.counter += 1;
    const loan: Loan = {
      id: `loan-${this.counter}`,
      bookId: data.bookId,
      userId: data.userId,
      borrowedAt: new Date(data.dueAt.getTime() - 7 * DAY_MS),
      dueAt: data.dueAt,
      returnedAt: null,
      fineAmount: null,
      createdAt: new Date(T0),
      updatedAt: new Date(T0),
    };
    this.loans.push(loan);
    return loan;
  }

  async findById(id: string): Promise<Loan | null> {
    return this.loans.find((loan) => loan.id === id) ?? null;
  }

  async findActiveByBookAndUser(bookId: string, userId: string): Promise<Loan | null> {
    return (
      this.loans.find(
        (loan) => loan.bookId === bookId && loan.userId === userId && loan.returnedAt === null,
      ) ?? null
    );
  }

  async countActiveByUser(userId: string): Promise<number> {
    return this.loans.filter((loan) => loan.userId === userId && loan.returnedAt === null).length;
  }

  async countActiveByBook(bookId: string): Promise<number> {
    return this.loans.filter((loan) => loan.bookId === bookId && loan.returnedAt === null).length;
  }

  async markReturned(id: string, returnedAt: Date, fineAmount: number): Promise<Loan> {
    const loan = this.loans.find((item) => item.id === id);
    assert.ok(loan);
    loan.returnedAt = returnedAt;
    loan.fineAmount = fineAmount;
    return loan;
  }

  async updateDueAt(id: string, dueAt: Date): Promise<Loan> {
    const loan = this.loans.find((item) => item.id === id);
    assert.ok(loan);
    loan.dueAt = dueAt;
    return loan;
  }

  async findAll(_status: string, _now: Date) {
    const now = new Date("2026-12-01T00:00:00Z");
    return this.loans.map((loan) => ({
      ...loan,
      book: books.find((book) => book.id === loan.bookId)!,
      user: {
        id: loan.userId,
        name: "",
        email: "",
        passwordHash: "",
        role: "STUDENT",
        avatarUrl: null,
        createdAt: now,
        updatedAt: now,
      },
    }));
  }

  async findByUser(userId: string): Promise<LoanWithBook[]> {
    return this.loans
      .filter((loan) => loan.userId === userId)
      .map((loan) => ({ ...loan, book: books.find((book) => book.id === loan.bookId)! }));
  }
}

const repo = new FakeLoanRepo();
const app = express();
app.use(express.json());
app.use(
  "/api/loans",
  createLoansRouter({ loans: repo, books: fakeBooks, jwtSecret: SECRET, now: () => nowValue }),
);
app.use(
  (err: unknown, _req: express.Request, res: express.Response, _next: express.NextFunction) => {
    res.status(500).json({ error: err instanceof Error ? err.message : "error" });
  },
);

let server: ReturnType<typeof app.listen>;
let base = "";

function tokenFor(id: string) {
  return signAuthToken({ id, email: `${id}@example.com`, role: "STUDENT" }, SECRET);
}

async function borrow(token: string, bookId: string) {
  const res = await fetch(`${base}/api/loans`, {
    method: "POST",
    headers: { "Content-Type": "application/json", Authorization: `Bearer ${token}` },
    body: JSON.stringify({ bookId }),
  });
  return { status: res.status, body: (await res.json()) as Record<string, unknown> };
}

beforeEach(() => {
  repo.loans.length = 0;
  repo.counter = 0;
  nowValue = new Date(T0);
  server = app.listen(0);
  base = `http://127.0.0.1:${(server.address() as { port: number }).port}`;
});

afterEach(() => {
  server.close();
});

describe("loans routes", () => {
  it("borrows a book with a due date seven days out", async () => {
    const { status, body } = await borrow(tokenFor("u1"), "book-1");
    assert.equal(status, 201);
    const loan = body.loan as Loan;
    assert.equal(loan.bookId, "book-1");
    assert.equal(loan.dueAt, new Date(T0.getTime() + 7 * DAY_MS).toISOString());
    assert.equal(loan.returnedAt, null);
  });

  it("rejects borrowing a missing book with 404", async () => {
    const { status } = await borrow(tokenFor("u1"), "book-404");
    assert.equal(status, 404);
  });

  it("rejects a duplicate active loan for the same book", async () => {
    await borrow(tokenFor("u1"), "book-2");
    const { status } = await borrow(tokenFor("u1"), "book-2");
    assert.equal(status, 409);
  });

  it("rejects borrowing when all copies are out", async () => {
    await borrow(tokenFor("u1"), "book-1");
    const { status, body } = await borrow(tokenFor("u2"), "book-1");
    assert.equal(status, 409);
    assert.equal(body.error, "Semua salinan sedang dipinjam.");
  });

  it("enforces the three active loan limit", async () => {
    await borrow(tokenFor("u1"), "book-1");
    await borrow(tokenFor("u1"), "book-2");
    await borrow(tokenFor("u1"), "book-3");
    const { status } = await borrow(tokenFor("u1"), "book-4");
    assert.equal(status, 409);
  });

  it("returns on time with no fine and rejects a second return", async () => {
    const { body } = await borrow(tokenFor("u1"), "book-1");
    const loanId = (body.loan as Loan).id;

    nowValue = new Date(T0.getTime() + 3 * DAY_MS);
    const res = await fetch(`${base}/api/loans/${loanId}/return`, {
      method: "POST",
      headers: { Authorization: `Bearer ${tokenFor("u1")}` },
    });
    assert.equal(res.status, 200);
    const returned = ((await res.json()) as { loan: Loan }).loan;
    assert.equal(returned.fineAmount, 0);
    assert.equal(returned.returnedAt, new Date(T0.getTime() + 3 * DAY_MS).toISOString());

    const again = await fetch(`${base}/api/loans/${loanId}/return`, {
      method: "POST",
      headers: { Authorization: `Bearer ${tokenFor("u1")}` },
    });
    assert.equal(again.status, 409);
  });

  it("charges Rp1.000 per late day", async () => {
    const { body } = await borrow(tokenFor("u1"), "book-1");
    const loanId = (body.loan as Loan).id;

    nowValue = new Date(T0.getTime() + 9 * DAY_MS);
    const res = await fetch(`${base}/api/loans/${loanId}/return`, {
      method: "POST",
      headers: { Authorization: `Bearer ${tokenFor("u1")}` },
    });
    const returned = ((await res.json()) as { loan: Loan }).loan;
    assert.equal(returned.fineAmount, 2000);
  });

  it("does not let another user return someone else's loan", async () => {
    const { body } = await borrow(tokenFor("u1"), "book-1");
    const loanId = (body.loan as Loan).id;

    const res = await fetch(`${base}/api/loans/${loanId}/return`, {
      method: "POST",
      headers: { Authorization: `Bearer ${tokenFor("u2")}` },
    });
    assert.equal(res.status, 404);
  });

  it("requires authentication", async () => {
    const res = await fetch(`${base}/api/loans`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ bookId: "book-1" }),
    });
    assert.equal(res.status, 401);
  });

  it("lists only the caller's loans with book details at /me", async () => {
    await borrow(tokenFor("u1"), "book-2");
    await borrow(tokenFor("u2"), "book-3");

    const res = await fetch(`${base}/api/loans/me`, {
      headers: { Authorization: `Bearer ${tokenFor("u1")}` },
    });
    const body = (await res.json()) as { loans: LoanWithBook[] };
    assert.equal(body.loans.length, 1);
    assert.equal(body.loans[0]?.book.id, "book-2");
  });

  it("renews an active on-time loan once for 7 days and rejects a second renewal", async () => {
    const { body } = await borrow(tokenFor("u1"), "book-1");
    const created = body.loan as Loan;

    nowValue = new Date(T0.getTime() + 5 * DAY_MS);
    const first = await fetch(`${base}/api/loans/${created.id}/renew`, {
      method: "POST",
      headers: { Authorization: `Bearer ${tokenFor("u1")}` },
    });
    assert.equal(first.status, 200);
    const renewed = ((await first.json()) as { loan: Loan }).loan;
    assert.equal(
      new Date(renewed.dueAt).getTime(),
      new Date(created.dueAt).getTime() + 7 * DAY_MS,
    );

    const second = await fetch(`${base}/api/loans/${created.id}/renew`, {
      method: "POST",
      headers: { Authorization: `Bearer ${tokenFor("u1")}` },
    });
    assert.equal(second.status, 409);
  });

  it("rejects renewal when overdue, returned, owned by another user, or unauthenticated", async () => {
    const { body } = await borrow(tokenFor("u1"), "book-1");
    const loanId = (body.loan as Loan).id;

    const unauth = await fetch(`${base}/api/loans/${loanId}/renew`, {
      method: "POST",
    });
    assert.equal(unauth.status, 401);

    const otherUser = await fetch(`${base}/api/loans/${loanId}/renew`, {
      method: "POST",
      headers: { Authorization: `Bearer ${tokenFor("u2")}` },
    });
    assert.equal(otherUser.status, 404);

    nowValue = new Date(T0.getTime() + 8 * DAY_MS);
    const overdue = await fetch(`${base}/api/loans/${loanId}/renew`, {
      method: "POST",
      headers: { Authorization: `Bearer ${tokenFor("u1")}` },
    });
    assert.equal(overdue.status, 409);

    await fetch(`${base}/api/loans/${loanId}/return`, {
      method: "POST",
      headers: { Authorization: `Bearer ${tokenFor("u1")}` },
    });
    const returned = await fetch(`${base}/api/loans/${loanId}/renew`, {
      method: "POST",
      headers: { Authorization: `Bearer ${tokenFor("u1")}` },
    });
    assert.equal(returned.status, 409);
  });
});
