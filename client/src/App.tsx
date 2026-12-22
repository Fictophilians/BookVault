import { useEffect, useRef, useState } from "react";
import { BookOpen, Search } from "lucide-react";
import { fetchBooks, type Book } from "./lib/api";
import BookCard from "./components/BookCard";

type LoadState = "loading" | "ready" | "error";

export default function App() {
  const [books, setBooks] = useState<Book[]>([]);
  const [state, setState] = useState<LoadState>("loading");
  const [query, setQuery] = useState("");
  const [debouncedQuery, setDebouncedQuery] = useState("");
  const [reloadKey, setReloadKey] = useState(0);
  const searchRef = useRef<HTMLInputElement>(null);

  useEffect(() => {
    const timer = window.setTimeout(() => setDebouncedQuery(query), 250);
    return () => window.clearTimeout(timer);
  }, [query]);

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (e.key !== "/") return;
      const target = e.target as HTMLElement | null;
      const tag = target?.tagName;
      if (tag === "INPUT" || tag === "TEXTAREA" || tag === "SELECT" || target?.isContentEditable) return;
      if (e.metaKey || e.ctrlKey || e.altKey) return;
      e.preventDefault();
      searchRef.current?.focus();
    };
    document.addEventListener("keydown", onKey);
    return () => document.removeEventListener("keydown", onKey);
  }, []);

  useEffect(() => {
    const controller = new AbortController();
    setState("loading");
    (async () => {
      try {
        const results = await fetchBooks(debouncedQuery, controller.signal);
        setBooks(results);
        setState("ready");
      } catch (error) {
        if ((error as Error).name === "AbortError") return;
        console.error(error);
        setState("error");
      }
    })();
    return () => controller.abort();
  }, [debouncedQuery, reloadKey]);

  return (
    <div className="min-h-screen bg-bg-base text-text-main">
      <header className="border-b border-surface-border bg-surface-card">
        <div className="mx-auto flex h-16 max-w-6xl items-center justify-between px-4 sm:px-6">
          <span className="flex items-center gap-2 font-display text-xl font-semibold tracking-tight">
            <BookOpen size={22} aria-hidden="true" className="text-primary" />
            BookVault
          </span>
          <span className="font-mono text-xs uppercase tracking-[0.08em] text-text-muted">
            GET /api/books
          </span>
        </div>
      </header>

      <main className="mx-auto max-w-6xl px-4 py-10 sm:px-6 sm:py-14">
        <h1 className="font-display text-4xl font-semibold tracking-tight sm:text-5xl">Katalog Buku</h1>
        <p className="mt-3 max-w-xl text-text-muted">
          Cari judul atau penulis, lalu lihat salinan yang tersedia sebelum meminjam.
        </p>

        <div className="relative mt-8 max-w-xl">
          <Search
            size={18}
            aria-hidden="true"
            className="pointer-events-none absolute left-3 top-1/2 -translate-y-1/2 text-text-muted"
          />
          <input
            ref={searchRef}
            type="search"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            aria-label="Cari judul atau penulis"
            placeholder="Cari judul atau penulis…"
            className="min-h-11 w-full rounded-lg border border-surface-border bg-surface-card py-2.5 pl-10 pr-12 text-base text-text-main placeholder:text-text-muted"
          />
          <kbd
            aria-hidden="true"
            className="pointer-events-none absolute right-3 top-1/2 hidden -translate-y-1/2 rounded border border-surface-border bg-bg-base px-1.5 py-0.5 font-mono text-[11px] text-text-muted sm:block"
          >
            /
          </kbd>
        </div>

        {state === "loading" ? (
          <div className="mt-8 grid gap-4 sm:grid-cols-2 lg:grid-cols-3" aria-busy="true" aria-label="Memuat katalog">
            {Array.from({ length: 6 }).map((_, i) => (
              <div key={i} className="h-28 animate-pulse rounded-lg bg-accent-soft" />
            ))}
          </div>
        ) : state === "error" ? (
          <div
            role="alert"
            className="mt-8 rounded-lg border border-danger/40 bg-surface-card p-8 text-center"
          >
            <p className="font-display text-xl font-semibold">Katalog tidak bisa dimuat</p>
            <p className="mt-2 text-sm text-text-muted">
              Terjadi masalah saat mengambil data buku. Coba lagi sebentar.
            </p>
            <button
              type="button"
              onClick={() => setReloadKey((key) => key + 1)}
              className="mt-5 inline-flex min-h-11 items-center rounded-md bg-primary px-5 py-2.5 text-sm font-medium text-primary-contrast transition-all duration-200 hover:-translate-y-px active:scale-[0.98]"
            >
              Coba lagi
            </button>
          </div>
        ) : books.length === 0 ? (
          <div className="mt-8 rounded-lg border border-dashed border-surface-border bg-surface-card p-8 text-center">
            <p className="font-display text-xl font-semibold">Tidak ada buku yang cocok</p>
            <p className="mt-2 text-sm text-text-muted">
              Coba kata kunci lain, atau hapus pencarian untuk melihat semua koleksi.
            </p>
            <button
              type="button"
              onClick={() => setQuery("")}
              className="mt-5 inline-flex min-h-11 items-center rounded-md border border-surface-border px-5 py-2.5 text-sm font-medium text-text-main transition-all duration-200 hover:border-primary/50 hover:text-primary active:scale-[0.98]"
            >
              Lihat semua buku
            </button>
          </div>
        ) : (
          <div className="mt-8 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
            {books.map((book) => (
              <BookCard key={book.id} book={book} />
            ))}
          </div>
        )}
      </main>
    </div>
  );
}
