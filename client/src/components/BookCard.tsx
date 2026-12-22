import type { Book } from "../lib/api";
import { cn } from "../lib/utils";

const GENRE_SPINE: Record<string, string> = {
  Novel: "bg-spine-novel",
  "Novel Sejarah": "bg-spine-history",
  Sejarah: "bg-spine-history",
  "Pengembangan Diri": "bg-spine-self",
  Fantasi: "bg-spine-fantasy",
  Misteri: "bg-spine-mystery",
};

function initials(title: string) {
  return title
    .split(/\s+/)
    .filter(Boolean)
    .slice(0, 2)
    .map((word) => word[0]?.toUpperCase() ?? "")
    .join("");
}

export default function BookCard({ book }: { book: Book }) {
  const available = book.availableCopies > 0;
  const spine = GENRE_SPINE[book.genre] ?? "bg-spine-gold";

  return (
    <article className="flex gap-4 rounded-lg border border-surface-border bg-surface-card p-4 transition-colors duration-200 hover:border-primary/40">
      <div
        aria-hidden="true"
        className={cn(
          "flex aspect-[3/4] w-14 shrink-0 items-center justify-center self-start rounded-sm p-1 text-center shadow-sm sm:w-16",
          spine,
        )}
      >
        <span className="font-display text-lg font-semibold text-white">{initials(book.title)}</span>
      </div>

      <div className="min-w-0 flex-1">
        <p className="font-mono text-[11px] font-medium uppercase tracking-[0.08em] text-text-muted">
          {book.genre}
        </p>
        <h3 className="mt-1 font-display text-lg font-semibold leading-snug text-text-main">{book.title}</h3>
        <p className="mt-0.5 truncate text-sm text-text-muted">{book.author}</p>
        <p className="mt-2">
          <span
            className={cn(
              "inline-flex items-center gap-1.5 rounded-full border px-2.5 py-1 font-mono text-[11px] font-medium uppercase tracking-[0.08em]",
              available
                ? "border-success/40 bg-success/10 text-success"
                : "border-warning/40 bg-warning/10 text-warning",
            )}
          >
            <span aria-hidden="true" className={cn("h-1.5 w-1.5 rounded-full", available ? "bg-success" : "bg-warning")} />
            {available
              ? `Tersedia · ${book.availableCopies} salinan`
              : "Habis · sedang dipinjam"}
          </span>
        </p>
      </div>
    </article>
  );
}
