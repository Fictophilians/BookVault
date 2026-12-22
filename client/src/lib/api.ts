export interface Book {
  id: string;
  title: string;
  author: string;
  genre: string;
  copiesTotal: number;
  availableCopies: number;
  createdAt: string;
  updatedAt: string;
}

export async function fetchBooks(search: string, signal?: AbortSignal): Promise<Book[]> {
  const query = search.trim();
  const url = query ? `/api/books?q=${encodeURIComponent(query)}` : "/api/books";
  const res = await fetch(url, { signal });
  if (!res.ok) throw new Error(`GET /api/books failed: ${res.status}`);
  const body = (await res.json()) as { books: Book[] };
  return body.books;
}
