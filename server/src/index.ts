import express from "express";
import { createBooksRouter } from "./routes/books.js";
import { prismaBookRepo } from "./repos/books.js";

const app = express();
const port = Number(process.env.PORT ?? 4000);

app.use(express.json());

app.get("/api/health", (_req, res) => {
  res.json({ ok: true, service: "bookvault" });
});

app.use("/api/books", createBooksRouter(prismaBookRepo));

app.use(
  (
    err: unknown,
    _req: express.Request,
    res: express.Response,
    _next: express.NextFunction,
  ) => {
    console.error(err);
    res.status(500).json({ error: "Internal server error" });
  },
);

if (process.env.NODE_ENV !== "test") {
  app.listen(port, () => {
    console.log(`bookvault server listening on http://localhost:${port}`);
  });
}

export default app;
