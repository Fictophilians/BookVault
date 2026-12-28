import assert from "node:assert/strict";
import { after, describe, it } from "node:test";
import express from "express";
import { createRateLimiter } from "./rateLimit.ts";

const app = express();
app.get("/ping", createRateLimiter({ limit: 2, windowMs: 60_000 }), (_req, res) => {
  res.json({ ok: true });
});

const server = app.listen(0);
const base = `http://127.0.0.1:${(server.address() as { port: number }).port}`;

after(() => {
  server.close();
});

describe("rate limiter", () => {
  it("allows requests up to the limit and then rejects with 429", async () => {
    const first = await fetch(`${base}/ping`);
    assert.equal(first.status, 200);
    const second = await fetch(`${base}/ping`);
    assert.equal(second.status, 200);

    const third = await fetch(`${base}/ping`);
    assert.equal(third.status, 429);
    assert.ok(Number(third.headers.get("retry-after")) > 0);
    const body = (await third.json()) as { error: string };
    assert.equal(body.error, "Terlalu banyak percobaan. Coba lagi nanti.");
  });
});
