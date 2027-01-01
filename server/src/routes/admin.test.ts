import assert from "node:assert/strict";
import { after, beforeEach, describe, it } from "node:test";
import express from "express";
import type { Book, Loan, User } from "@prisma/client";
import { createAdminRouter } from "./admin.ts";
import type { BookRepo } from "./books.ts";
import type { LoanRepo, LoanWithBookAndUser } from "./loans.ts";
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

const users: User[] = [
  {
    id: "student-1",
    name: "Siswa Satu",
    email: "siswa@example.com",
    passwordHash: "x:y",
    role: "STUDENT",
    avatarUrl: null,
    createdAt: new Date(T0),
    updatedAt: new Date(T0),
  },
  {
    id: "admin-1",
    name: "Admin",
    email: "admin@example.com",
    passwordHash: "x:y",
    role: "ADMIN",
    avatarUrl: null,
    createdAt: new Date(T0),
    updatedAt: new Date(T0),
  },
];

let booksState: Book[] = [];
let loansState: Loan[] = [];
let loanCounter = 0;

function activeLoanCount(bookId: string) {
  return loansState.filter((loan) => loan.bookId === bookId && loan.returnedAt === null).length;
}

const fakeBooks: BookRepo = {
  async listBooks() {
    return booksState.map((book) => ({
      ...book,
      availableCopies: book.copiesTotal - activeLoanCount(book.id),
    }));
  },
  async listBooksPaged(_search, page, limit) {
    const all = booksState.map((book) => ({
      ...book,
      availableCopies: book.copiesTotal - activeLoanCount(book.id),
    }));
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
    return [...new Set(booksState.map((book) => book.genre))].sort((a, b) =>
      a.localeCompare(b),
    );
  },
  async findById(id: string) {
    return booksState.find((book) => book.id === id) ?? null;
  },
  async create(data) {
    if (booksState.some((book) => book.title === data.title)) {
      const err = new Error("Unique constraint failed") as Error & { code: string };
      err.code = "P2002";
      throw err;
    }
    loanCounter += 1;
    const now = new Date(T0);
    const book: Book = {
      id: `book-new-${loanCounter}`,
      ...data,
      createdAt: now,
      updatedAt: now,
    };
    booksState.push(book);
    return book;
  },
  async updateCopies(id: string, copiesTotal: number) {
    const book = booksState.find((item) => item.id === id);
    assert.ok(book);
    book.copiesTotal = copiesTotal;
    return book;
  },
  async updateBook(id: string, data) {
    const book = booksState.find((item) => item.id === id);
    assert.ok(book);
    if (
      data.title !== undefined &&
      booksState.some((other) => other.id !== id && other.title === data.title)
    ) {
      const err = new Error("Unique constraint failed") as Error & { code: string };
      err.code = "P2002";
      throw err;
    }
    if (data.title !== undefined) book.title = data.title;
    if (data.author !== undefined) book.author = data.author;
    if (data.genre !== undefined) book.genre = data.genre;
    if (data.copiesTotal !== undefined) book.copiesTotal = data.copiesTotal;
    book.updatedAt = new Date(T0);
    return book;
  },
  async deleteBook(id: string) {
    if (loansState.some((loan) => loan.bookId === id)) {
      const err = new Error("Foreign key constraint failed") as Error & { code: string };
      err.code = "P2003";
      throw err;
    }
    booksState = booksState.filter((book) => book.id !== id);
  },
};

function seedLoan(bookId: string, userId: string, dueInDays: number, returned = false): Loan {
  loanCounter += 1;
  const loan: Loan = {
    id: `loan-${loanCounter}`,
    bookId,
    userId,
    borrowedAt: new Date(T0.getTime() - 2 * DAY_MS),
    dueAt: new Date(T0.getTime() + dueInDays * DAY_MS),
    returnedAt: returned ? new Date(T0.getTime() - DAY_MS) : null,
    fineAmount: returned ? 0 : null,
    createdAt: new Date(T0),
    updatedAt: new Date(T0),
  };
  loansState.push(loan);
  return loan;
}

const fakeLoans: LoanRepo = {
  async create() {
    throw new Error("not used in admin tests");
  },
  async findById(id: string) {
    return loansState.find((loan) => loan.id === id) ?? null;
  },
  async findActiveByBookAndUser() {
    return null;
  },
  async countActiveByUser() {
    return 0;
  },
  async countActiveByBook(bookId: string) {
    return activeLoanCount(bookId);
  },
  async markReturned(id: string, returnedAt: Date, fineAmount: number) {
    const loan = loansState.find((item) => item.id === id);
    assert.ok(loan);
    loan.returnedAt = returnedAt;
    loan.fineAmount = fineAmount;
    return loan;
  },
  async updateDueAt(id: string, dueAt: Date) {
    const loan = loansState.find((item) => item.id === id);
    assert.ok(loan);
    loan.dueAt = dueAt;
    return loan;
  },
  async findByUser() {
    return [];
  },
  async findAll(status, now): Promise<LoanWithBookAndUser[]> {
    return loansState
      .filter((loan) => {
        if (status === "active") return loan.returnedAt === null;
        if (status === "overdue") return loan.returnedAt === null && loan.dueAt < now;
        if (status === "returned") return loan.returnedAt !== null;
        return true;
      })
      .map((loan) => ({
        ...loan,
        book: booksState.find((book) => book.id === loan.bookId)!,
        user: users.find((user) => user.id === loan.userId)!,
      }));
  },
};

const app = express();
app.use(express.json());
app.use(
  "/api/admin",
  createAdminRouter({ loans: fakeLoans, books: fakeBooks, jwtSecret: SECRET, now: () => nowValue }),
);
app.use(
  (err: unknown, _req: express.Request, res: express.Response, _next: express.NextFunction) => {
    res.status(500).json({ error: err instanceof Error ? err.message : "error" });
  },
);

const server = app.listen(0);
const base = `http://127.0.0.1:${(server.address() as { port: number }).port}`;

after(() => {
  server.close();
});

beforeEach(() => {
  nowValue = new Date(T0);
  booksState = [makeBook("book-1", 2), makeBook("book-2", 1)];
  loansState = [];
  loanCounter = 0;
});

const studentToken = signAuthToken(
  { id: "student-1", email: "siswa@example.com", role: "STUDENT" },
  SECRET,
);
const adminToken = signAuthToken(
  { id: "admin-1", email: "admin@example.com", role: "ADMIN" },
  SECRET,
);

function authHeader(token: string) {
  return { Authorization: `Bearer ${token}` };
}

describe("admin route guards", () => {
  it("rejects requests without a token with 401", async () => {
    const res = await fetch(`${base}/api/admin/loans`);
    assert.equal(res.status, 401);
  });

  it("rejects students with 403 on every admin route", async () => {
    const getRes = await fetch(`${base}/api/admin/loans`, { headers: authHeader(studentToken) });
    assert.equal(getRes.status, 403);

    const postRes = await fetch(`${base}/api/admin/books`, {
      method: "POST",
      headers: { "Content-Type": "application/json", ...authHeader(studentToken) },
      body: JSON.stringify({ title: "X", author: "Y", genre: "Novel", copiesTotal: 1 }),
    });
    assert.equal(postRes.status, 403);
  });

  it("allows admins through the guard", async () => {
    seedLoan("book-1", "student-1", 3);
    const res = await fetch(`${base}/api/admin/loans`, { headers: authHeader(adminToken) });
    assert.equal(res.status, 200);
    const body = (await res.json()) as { loans: unknown[] };
    assert.equal(body.loans.length, 1);
  });
});

describe("admin books", () => {
  it("creates a book that then appears in the catalog list", async () => {
    const res = await fetch(`${base}/api/admin/books`, {
      method: "POST",
      headers: { "Content-Type": "application/json", ...authHeader(adminToken) },
      body: JSON.stringify({
        title: "Negeri 5 Menara",
        author: "Ahmad Fuadi",
        genre: "Novel",
        copiesTotal: 2,
      }),
    });
    assert.equal(res.status, 201);
    const body = (await res.json()) as { book: { title: string; availableCopies: number } };
    assert.equal(body.book.title, "Negeri 5 Menara");
    assert.equal(body.book.availableCopies, 2);

    const catalog = await fakeBooks.listBooks("");
    assert.ok(catalog.some((book) => book.title === "Negeri 5 Menara"));
  });

  it("rejects a book with an empty title", async () => {
    const res = await fetch(`${base}/api/admin/books`, {
      method: "POST",
      headers: { "Content-Type": "application/json", ...authHeader(adminToken) },
      body: JSON.stringify({ title: "", author: "Y", genre: "Novel", copiesTotal: 1 }),
    });
    assert.equal(res.status, 400);
  });

  it("refuses to drop copies below the active loan count", async () => {
    seedLoan("book-1", "student-1", 3);

    const tooLow = await fetch(`${base}/api/admin/books/book-1`, {
      method: "PATCH",
      headers: { "Content-Type": "application/json", ...authHeader(adminToken) },
      body: JSON.stringify({ copiesTotal: 0 }),
    });
    assert.equal(tooLow.status, 409);

    const ok = await fetch(`${base}/api/admin/books/book-1`, {
      method: "PATCH",
      headers: { "Content-Type": "application/json", ...authHeader(adminToken) },
      body: JSON.stringify({ copiesTotal: 1 }),
    });
    assert.equal(ok.status, 200);
    const body = (await ok.json()) as { book: { copiesTotal: number; availableCopies: number } };
    assert.equal(body.book.copiesTotal, 1);
    assert.equal(body.book.availableCopies, 0);
  });

  it("returns 404 when patching a missing book", async () => {
    const res = await fetch(`${base}/api/admin/books/book-404`, {
      method: "PATCH",
      headers: { "Content-Type": "application/json", ...authHeader(adminToken) },
      body: JSON.stringify({ copiesTotal: 5 }),
    });
    assert.equal(res.status, 404);
  });

  it("returns 409 when creating a book with a duplicate title", async () => {
    const res = await fetch(`${base}/api/admin/books`, {
      method: "POST",
      headers: { "Content-Type": "application/json", ...authHeader(adminToken) },
      body: JSON.stringify({
        title: "Book book-1",
        author: "Author",
        genre: "Novel",
        copiesTotal: 2,
      }),
    });
    assert.equal(res.status, 409);
    const body = (await res.json()) as { error?: string };
    assert.equal(body.error, "Judul buku sudah ada.");
  });

  it("allows setting copiesTotal to 0 with no active loans and rejects negative values", async () => {
    const neg = await fetch(`${base}/api/admin/books/book-2`, {
      method: "PATCH",
      headers: { "Content-Type": "application/json", ...authHeader(adminToken) },
      body: JSON.stringify({ copiesTotal: -1 }),
    });
    assert.equal(neg.status, 400);

    const zero = await fetch(`${base}/api/admin/books/book-2`, {
      method: "PATCH",
      headers: { "Content-Type": "application/json", ...authHeader(adminToken) },
      body: JSON.stringify({ copiesTotal: 0 }),
    });
    assert.equal(zero.status, 200);
    const body = (await zero.json()) as { book: { copiesTotal: number; availableCopies: number } };
    assert.equal(body.book.copiesTotal, 0);
    assert.equal(body.book.availableCopies, 0);
  });

  it("edits book metadata, rejects empty body, and rejects duplicate title with 409", async () => {
    const empty = await fetch(`${base}/api/admin/books/book-1`, {
      method: "PATCH",
      headers: { "Content-Type": "application/json", ...authHeader(adminToken) },
      body: JSON.stringify({}),
    });
    assert.equal(empty.status, 400);

    const dup = await fetch(`${base}/api/admin/books/book-1`, {
      method: "PATCH",
      headers: { "Content-Type": "application/json", ...authHeader(adminToken) },
      body: JSON.stringify({ title: "Book book-2" }),
    });
    assert.equal(dup.status, 409);

    const ok = await fetch(`${base}/api/admin/books/book-1`, {
      method: "PATCH",
      headers: { "Content-Type": "application/json", ...authHeader(adminToken) },
      body: JSON.stringify({
        title: "  Laskar Pelangi  ",
        author: "Andrea Hirata",
        genre: "Novel",
      }),
    });
    assert.equal(ok.status, 200);
    const body = (await ok.json()) as {
      book: { title: string; author: string; genre: string; copiesTotal: number };
    };
    assert.equal(body.book.title, "Laskar Pelangi");
    assert.equal(body.book.author, "Andrea Hirata");
    assert.equal(body.book.genre, "Novel");
    assert.equal(body.book.copiesTotal, 2);
  });

  it("deletes unused books and guards active loans, loan history, missing books, and students", async () => {
    const student = await fetch(`${base}/api/admin/books/book-2`, {
      method: "DELETE",
      headers: authHeader(studentToken),
    });
    assert.equal(student.status, 403);

    const missing = await fetch(`${base}/api/admin/books/book-404`, {
      method: "DELETE",
      headers: authHeader(adminToken),
    });
    assert.equal(missing.status, 404);

    seedLoan("book-1", "student-1", 3);
    const active = await fetch(`${base}/api/admin/books/book-1`, {
      method: "DELETE",
      headers: authHeader(adminToken),
    });
    assert.equal(active.status, 409);

    seedLoan("book-2", "student-1", -2, true);
    const withHistory = await fetch(`${base}/api/admin/books/book-2`, {
      method: "DELETE",
      headers: authHeader(adminToken),
    });
    assert.equal(withHistory.status, 409);

    const created = await fetch(`${base}/api/admin/books`, {
      method: "POST",
      headers: { "Content-Type": "application/json", ...authHeader(adminToken) },
      body: JSON.stringify({
        title: "Buku Sementara",
        author: "Penulis",
        genre: "Fantasi",
        copiesTotal: 1,
      }),
    });
    assert.equal(created.status, 201);
    const createdId = ((await created.json()) as { book: { id: string } }).book.id;

    const deleted = await fetch(`${base}/api/admin/books/${createdId}`, {
      method: "DELETE",
      headers: authHeader(adminToken),
    });
    assert.equal(deleted.status, 200);
    const body = (await deleted.json()) as { ok: boolean; id: string };
    assert.deepEqual(body, { ok: true, id: createdId });
  });
});

describe("admin loans", () => {
  it("filters loans by status including overdue", async () => {
    const future = seedLoan("book-1", "student-1", 3);
    const overdue = seedLoan("book-2", "student-1", -2);
    const returned = seedLoan("book-1", "student-1", -1, true);

    const overdueRes = await fetch(`${base}/api/admin/loans?status=overdue`, {
      headers: authHeader(adminToken),
    });
    const overdueBody = (await overdueRes.json()) as { loans: Array<{ id: string }> };
    assert.deepEqual(
      overdueBody.loans.map((loan) => loan.id),
      [overdue.id],
    );

    const activeRes = await fetch(`${base}/api/admin/loans?status=active`, {
      headers: authHeader(adminToken),
    });
    const activeBody = (await activeRes.json()) as { loans: Array<{ id: string }> };
    assert.deepEqual(
      activeBody.loans.map((loan) => loan.id).sort(),
      [future.id, overdue.id].sort(),
    );

    const returnedRes = await fetch(`${base}/api/admin/loans?status=returned`, {
      headers: authHeader(adminToken),
    });
    const returnedBody = (await returnedRes.json()) as { loans: Array<{ id: string }> };
    assert.deepEqual(
      returnedBody.loans.map((loan) => loan.id),
      [returned.id],
    );

    const allRes = await fetch(`${base}/api/admin/loans?status=banana`, {
      headers: authHeader(adminToken),
    });
    const allBody = (await allRes.json()) as { loans: unknown[] };
    assert.equal(allBody.loans.length, 3);
  });

  it("force-returns a student's overdue loan with the shared fine rule", async () => {
    const loan = seedLoan("book-1", "student-1", -2);

    const res = await fetch(`${base}/api/admin/loans/${loan.id}/return`, {
      method: "POST",
      headers: authHeader(adminToken),
    });
    assert.equal(res.status, 200);
    const body = (await res.json()) as { loan: Loan };
    assert.equal(body.loan.fineAmount, 2000);
    assert.equal(body.loan.returnedAt, T0.toISOString());

    const again = await fetch(`${base}/api/admin/loans/${loan.id}/return`, {
      method: "POST",
      headers: authHeader(adminToken),
    });
    assert.equal(again.status, 409);
  });

  it("returns 404 when force-returning a missing loan", async () => {
    const res = await fetch(`${base}/api/admin/loans/loan-404/return`, {
      method: "POST",
      headers: authHeader(adminToken),
    });
    assert.equal(res.status, 404);
  });
});

describe("admin stats", () => {
  it("enforces admin auth and returns accurate library totals", async () => {
    const unauth = await fetch(`${base}/api/admin/stats`);
    assert.equal(unauth.status, 401);

    const student = await fetch(`${base}/api/admin/stats`, {
      headers: authHeader(studentToken),
    });
    assert.equal(student.status, 403);

    seedLoan("book-1", "student-1", 3); // active on time
    seedLoan("book-2", "student-1", -2); // active overdue
    const returned = seedLoan("book-1", "student-1", -4, true);
    returned.fineAmount = 3000;

    const res = await fetch(`${base}/api/admin/stats`, {
      headers: authHeader(adminToken),
    });
    assert.equal(res.status, 200);
    const body = (await res.json()) as {
      stats: {
        totalBooks: number;
        totalCopies: number;
        availableCopies: number;
        activeLoans: number;
        overdueLoans: number;
        totalFines: number;
      };
    };
    assert.deepEqual(body.stats, {
      totalBooks: 2,
      totalCopies: 3,
      availableCopies: 1,
      activeLoans: 2,
      overdueLoans: 1,
      totalFines: 3000,
    });
  });
});
