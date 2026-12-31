import assert from "node:assert/strict";
import { after, describe, it } from "node:test";
import express from "express";
import type { User } from "@prisma/client";
import { createAuthRouter } from "./auth.ts";
import { requireAuth, requireRole, signAuthToken } from "../middleware/auth.ts";
import type { NewUser, UserRepo } from "../repos/users.ts";

const SECRET = "test-secret";

class FakeUserRepo implements UserRepo {
  users = new Map<string, User>();
  counter = 0;

  async create(data: NewUser): Promise<User> {
    this.counter += 1;
    const now = new Date();
    const user: User = {
      id: `user-${this.counter}`,
      name: data.name,
      email: data.email,
      passwordHash: data.passwordHash,
      role: "STUDENT",
      avatarUrl: null,
      createdAt: now,
      updatedAt: now,
    };
    this.users.set(user.email, user);
    return user;
  }

  async findByEmail(email: string): Promise<User | null> {
    return this.users.get(email) ?? null;
  }

  async findById(id: string): Promise<User | null> {
    for (const user of this.users.values()) {
      if (user.id === id) return user;
    }
    return null;
  }

  async setAvatar(id: string, avatarUrl: string | null): Promise<User> {
    const user = await this.findById(id);
    if (!user) throw new Error("user not found");
    user.avatarUrl = avatarUrl;
    user.updatedAt = new Date();
    return user;
  }

  async updateName(id: string, name: string): Promise<User> {
    const user = await this.findById(id);
    if (!user) throw new Error("user not found");
    user.name = name;
    user.updatedAt = new Date();
    return user;
  }

  async updatePassword(id: string, passwordHash: string): Promise<User> {
    const user = await this.findById(id);
    if (!user) throw new Error("user not found");
    user.passwordHash = passwordHash;
    user.updatedAt = new Date();
    return user;
  }
}

const repo = new FakeUserRepo();
const app = express();
app.use(express.json({ limit: "512kb" }));
app.use(
  "/api/auth",
  createAuthRouter(repo, { jwtSecret: SECRET, rateLimit: { limit: 100 } }),
);
app.get("/api/admin-only", requireAuth(SECRET), requireRole("ADMIN"), (_req, res) => {
  res.json({ ok: true });
});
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

async function postJson(path: string, body: unknown) {
  const res = await fetch(`${base}${path}`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(body),
  });
  return { status: res.status, body: (await res.json()) as Record<string, unknown> };
}

describe("auth routes", () => {
  let token = "";

  it("registers a new user, hashes the password, and returns a token", async () => {
    const { status, body } = await postJson("/api/auth/register", {
      name: "Adi",
      email: "ADI@example.com",
      password: "rahasia123",
    });
    assert.equal(status, 201);
    const user = body.user as Record<string, unknown>;
    assert.equal(user.email, "adi@example.com");
    assert.equal(user.role, "STUDENT");
    assert.equal("passwordHash" in user, false);
    assert.equal(typeof body.token, "string");
    token = body.token as string;

    const stored = repo.users.get("adi@example.com");
    assert.ok(stored);
    assert.notEqual(stored.passwordHash, "rahasia123");
    assert.match(stored.passwordHash, /^[0-9a-f]{32}:[0-9a-f]{128}$/);
  });

  it("rejects a duplicate email with 409", async () => {
    const { status } = await postJson("/api/auth/register", {
      name: "Adi Lain",
      email: "adi@example.com",
      password: "rahasia123",
    });
    assert.equal(status, 409);
  });

  it("rejects a short password with 400", async () => {
    const { status } = await postJson("/api/auth/register", {
      name: "Baru",
      email: "baru@example.com",
      password: "short",
    });
    assert.equal(status, 400);
  });

  it("rejects login with a wrong password", async () => {
    const { status, body } = await postJson("/api/auth/login", {
      email: "adi@example.com",
      password: "salahsemua",
    });
    assert.equal(status, 401);
    assert.equal(body.error, "Email atau password salah.");
  });

  it("logs in with the correct password", async () => {
    const { status, body } = await postJson("/api/auth/login", {
      email: "adi@example.com",
      password: "rahasia123",
    });
    assert.equal(status, 200);
    assert.equal(typeof body.token, "string");
  });

  it("requires a token for /api/auth/me and returns the current user", async () => {
    const unauthenticated = await fetch(`${base}/api/auth/me`);
    assert.equal(unauthenticated.status, 401);

    const res = await fetch(`${base}/api/auth/me`, {
      headers: { Authorization: `Bearer ${token}` },
    });
    assert.equal(res.status, 200);
    const body = (await res.json()) as { user: Record<string, unknown> };
    assert.equal(body.user.email, "adi@example.com");
  });

  it("syncs a valid avatar and returns it from /me", async () => {
    const tinyPng =
      "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8Xw8AAwMCAO+ip1sAAAAASUVORK5CYII=";
    const res = await fetch(`${base}/api/auth/avatar`, {
      method: "PUT",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${token}`,
      },
      body: JSON.stringify({ avatar: tinyPng }),
    });
    assert.equal(res.status, 200);
    const body = (await res.json()) as { user: Record<string, unknown> };
    assert.equal(body.user.avatarUrl, tinyPng);

    const me = await fetch(`${base}/api/auth/me`, {
      headers: { Authorization: `Bearer ${token}` },
    });
    const meBody = (await me.json()) as { user: Record<string, unknown> };
    assert.equal(meBody.user.avatarUrl, tinyPng);

    const tinyJpeg = `data:image/jpeg;base64,${Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10]).toString("base64")}`;
    const jpegRes = await fetch(`${base}/api/auth/avatar`, {
      method: "PUT",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${token}`,
      },
      body: JSON.stringify({ avatar: tinyJpeg }),
    });
    assert.equal(jpegRes.status, 200);
    const jpegBody = (await jpegRes.json()) as { user: Record<string, unknown> };
    assert.equal(jpegBody.user.avatarUrl, tinyJpeg);
  });

  it("rejects invalid, spoofed, oversized, and unauthenticated avatar uploads", async () => {
    const headers = {
      "Content-Type": "application/json",
      Authorization: `Bearer ${token}`,
    };

    const invalid = await fetch(`${base}/api/auth/avatar`, {
      method: "PUT",
      headers,
      body: JSON.stringify({ avatar: "data:text/plain;base64,aGVsbG8=" }),
    });
    assert.equal(invalid.status, 400);

    const spoofedPng = await fetch(`${base}/api/auth/avatar`, {
      method: "PUT",
      headers,
      body: JSON.stringify({ avatar: "data:image/png;base64,aGVsbG8=" }),
    });
    assert.equal(spoofedPng.status, 400);

    const truncatedPngHeader = await fetch(`${base}/api/auth/avatar`, {
      method: "PUT",
      headers,
      body: JSON.stringify({ avatar: "data:image/png;base64,iVBORw==" }),
    });
    assert.equal(truncatedPngHeader.status, 400);

    const oversized = await fetch(`${base}/api/auth/avatar`, {
      method: "PUT",
      headers,
      body: JSON.stringify({
        avatar: `data:image/jpeg;base64,${"A".repeat(420_000)}`,
      }),
    });
    assert.equal(oversized.status, 413);

    const unauthenticated = await fetch(`${base}/api/auth/avatar`, {
      method: "PUT",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ avatar: "data:image/png;base64,iVBORw0KGgo=" }),
    });
    assert.equal(unauthenticated.status, 401);
  });

  it("deletes the synced avatar and requires auth", async () => {
    const unauthenticated = await fetch(`${base}/api/auth/avatar`, {
      method: "DELETE",
    });
    assert.equal(unauthenticated.status, 401);

    const res = await fetch(`${base}/api/auth/avatar`, {
      method: "DELETE",
      headers: { Authorization: `Bearer ${token}` },
    });
    assert.equal(res.status, 200);
    const body = (await res.json()) as { user: Record<string, unknown> };
    assert.equal(body.user.avatarUrl, null);
  });

  it("blocks students from admin-only routes but allows admins", async () => {
    const studentRes = await fetch(`${base}/api/admin-only`, {
      headers: { Authorization: `Bearer ${token}` },
    });
    assert.equal(studentRes.status, 403);

    const adminToken = signAuthToken(
      { id: "admin-1", email: "admin@example.com", role: "ADMIN" },
      SECRET,
    );
    const adminRes = await fetch(`${base}/api/admin-only`, {
      headers: { Authorization: `Bearer ${adminToken}` },
    });
    assert.equal(adminRes.status, 200);
  });

  it("updates the display name via PATCH /api/auth/me and rejects invalid input", async () => {
    const unauth = await fetch(`${base}/api/auth/me`, {
      method: "PATCH",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ name: "Adi Baru" }),
    });
    assert.equal(unauth.status, 401);

    const headers = {
      "Content-Type": "application/json",
      Authorization: `Bearer ${token}`,
    };
    const empty = await fetch(`${base}/api/auth/me`, {
      method: "PATCH",
      headers,
      body: JSON.stringify({ name: "   " }),
    });
    assert.equal(empty.status, 400);

    const tooLong = await fetch(`${base}/api/auth/me`, {
      method: "PATCH",
      headers,
      body: JSON.stringify({ name: "A".repeat(81) }),
    });
    assert.equal(tooLong.status, 400);

    const updated = await fetch(`${base}/api/auth/me`, {
      method: "PATCH",
      headers,
      body: JSON.stringify({ name: "  Adi Setio Updated  " }),
    });
    assert.equal(updated.status, 200);
    const body = (await updated.json()) as { user: { name: string } };
    assert.equal(body.user.name, "Adi Setio Updated");

    const me = await fetch(`${base}/api/auth/me`, {
      headers: { Authorization: `Bearer ${token}` },
    });
    const meBody = (await me.json()) as { user: { name: string } };
    assert.equal(meBody.user.name, "Adi Setio Updated");
  });

  it("changes password via PUT /api/auth/password and validates rules", async () => {
    const created = await fetch(`${base}/api/auth/register`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        name: "Password Tester",
        email: "pwchange@example.com",
        password: "password-lama-1",
      }),
    });
    assert.equal(created.status, 201);
    const { token: pwToken } = (await created.json()) as { token: string };
    const headers = {
      "Content-Type": "application/json",
      Authorization: `Bearer ${pwToken}`,
    };

    const unauth = await fetch(`${base}/api/auth/password`, {
      method: "PUT",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        currentPassword: "password-lama-1",
        newPassword: "password-baru-2",
      }),
    });
    assert.equal(unauth.status, 401);

    const wrong = await fetch(`${base}/api/auth/password`, {
      method: "PUT",
      headers,
      body: JSON.stringify({
        currentPassword: "salah-banget",
        newPassword: "password-baru-2",
      }),
    });
    assert.equal(wrong.status, 401);

    const shortPw = await fetch(`${base}/api/auth/password`, {
      method: "PUT",
      headers,
      body: JSON.stringify({
        currentPassword: "password-lama-1",
        newPassword: "123",
      }),
    });
    assert.equal(shortPw.status, 400);

    const same = await fetch(`${base}/api/auth/password`, {
      method: "PUT",
      headers,
      body: JSON.stringify({
        currentPassword: "password-lama-1",
        newPassword: "password-lama-1",
      }),
    });
    assert.equal(same.status, 400);

    const changed = await fetch(`${base}/api/auth/password`, {
      method: "PUT",
      headers,
      body: JSON.stringify({
        currentPassword: "password-lama-1",
        newPassword: "password-baru-2",
      }),
    });
    assert.equal(changed.status, 200);

    const oldLogin = await fetch(`${base}/api/auth/login`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        email: "pwchange@example.com",
        password: "password-lama-1",
      }),
    });
    assert.equal(oldLogin.status, 401);

    const newLogin = await fetch(`${base}/api/auth/login`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        email: "pwchange@example.com",
        password: "password-baru-2",
      }),
    });
    assert.equal(newLogin.status, 200);
  });
});
