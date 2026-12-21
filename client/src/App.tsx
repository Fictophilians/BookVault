import { useEffect, useState } from "react";

type HealthState = "checking" | "ok" | "error";

export default function App() {
  const [health, setHealth] = useState<HealthState>("checking");

  useEffect(() => {
    let cancelled = false;
    (async () => {
      try {
        const res = await fetch("/api/health");
        if (!res.ok) throw new Error(String(res.status));
        if (!cancelled) setHealth("ok");
      } catch {
        if (!cancelled) setHealth("error");
      }
    })();
    return () => {
      cancelled = true;
    };
  }, []);

  return (
    <main className="mx-auto flex min-h-screen max-w-3xl flex-col items-start justify-center px-4 py-16 sm:px-6">
      <p className="font-mono text-xs uppercase tracking-[0.08em] text-text-muted">GET /api/health</p>
      <h1 className="mt-3 font-display text-4xl font-semibold tracking-tight">BookVault</h1>
      <p className="mt-3 max-w-xl text-text-muted">
        Katalog buku dan peminjaman perpustakaan sekolah. Fondasi aplikasi sedang dibangun —
        katalog buku menyusul sebagai langkah berikutnya.
      </p>
      <p className="mt-6 inline-flex items-center gap-2 rounded-sm border border-surface-border bg-surface-card px-3 py-2 font-mono text-xs">
        <span
          aria-hidden="true"
          className={
            health === "ok"
              ? "h-2 w-2 rounded-full bg-success"
              : health === "error"
                ? "h-2 w-2 rounded-full bg-danger"
                : "h-2 w-2 animate-pulse rounded-full bg-text-muted"
          }
        />
        <span role="status">
          api: {health === "ok" ? "200 OK" : health === "error" ? "tidak terhubung" : "memeriksa…"}
        </span>
      </p>
    </main>
  );
}
