-- AlterTable: book titles become unique so the seed can upsert by title
-- without deleting rows that still have active loans.
CREATE UNIQUE INDEX "Book_title_key" ON "Book"("title");
