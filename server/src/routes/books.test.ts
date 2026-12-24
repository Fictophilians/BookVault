import assert from "node:assert/strict";
import { after, describe, it } from "node:test";
import express from "express";
import type { Book } from "@prisma/client";
import { createBooksRouter, type BookRepo, type BookWithAvailability } from "./books.ts";

const sampleBooks: BookWithAvailability[] = [
  {
    id: "book-1",
    title: "Laskar Pelangi",
    author: "Andrea Hirata",
    genre: "Novel",
    copiesTotal: 3,
    availableCopies: 3,
    createdAt: new Date("2026-12-01T00:00:00Z"),
    updatedAt: new Date("2026-12-01T00:00:00Z"),
  },
  {
    id: "book-2",
    title: "Bumi Manusia",
    author: "Pramoedya Ananta Toer",
    genre: "Novel Sejarah",
    copiesTotal: 2,
    availableCopies: 2,
    createdAt: new Date("2026-12-01T00:00:00Z"),
    updatedAt: new Date("2026-12-01T00:00:00Z"),
  },
];

let repoSearch = "";
const fakeRepo: BookRepo = {
  async listBooks(search: string) {
    repoSearch = search;
    const needle = search.toLowerCase();
    return sampleBooks.filter(
      (book) =>
        needle === "" ||
        book.title.toLowerCase().includes(needle) ||
        book.author.toLowerCase().includes(needle),
    );
  },
  async findById(id: string) {
    return sampleBooks.find((book) => book.id === id) ?? null;
  },
  async create(data) {
    const now = new Date();
    const book: BookWithAvailability = {
      id: `book-${sampleBooks.length + 1}`,
      ...data,
      availableCopies: data.copiesTotal,
      createdAt: now,
      updatedAt: now,
    };
    sampleBooks.push(book);
    return book;
  },
  async updateCopies(id: string, copiesTotal: number) {
    const book = sampleBooks.find((item) => item.id === id);
    if (!book) throw new Error("book not found");
    book.copiesTotal = copiesTotal;
    book.availableCopies = copiesTotal;
    return book;
  },
};

const app = express();
app.use("/api/books", createBooksRouter(fakeRepo));
const errorHandler = (
  err: unknown,
  _req: express.Request,
  res: express.Response,
  _next: express.NextFunction,
) => {
  res.status(500).json({ error: err instanceof Error ? err.message : "error" });
};
app.use(errorHandler);

const server = app.listen(0);
const base = `http://127.0.0.1:${(server.address() as { port: number }).port}`;

after(() => {
  server.close();
});

describe("GET /api/books", () => {
  it("returns all books with availableCopies when no query is given", async () => {
    const res = await fetch(`${base}/api/books`);
    assert.equal(res.status, 200);
    const body = (await res.json()) as { books: Array<Book & { availableCopies: number }> };
    assert.equal(body.books.length, 2);
    assert.equal(body.books[0]?.availableCopies, 3);
    assert.equal(repoSearch, "");
  });

  it("passes the trimmed search query to the repository", async () => {
    const res = await fetch(`${base}/api/books?q=%20laskar%20`);
    assert.equal(res.status, 200);
    const body = (await res.json()) as { books: Book[] };
    assert.equal(repoSearch, "laskar");
    assert.deepEqual(
      body.books.map((b) => b.title),
      ["Laskar Pelangi"],
    );
  });

  it("searches by author as well as title", async () => {
    const res = await fetch(`${base}/api/books?q=pramoedya`);
    const body = (await res.json()) as { books: Book[] };
    assert.deepEqual(
      body.books.map((b) => b.title),
      ["Bumi Manusia"],
    );
  });
});
