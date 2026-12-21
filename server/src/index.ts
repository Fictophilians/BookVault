import express from "express";

const app = express();
const port = Number(process.env.PORT ?? 4000);

app.use(express.json());

app.get("/api/health", (_req, res) => {
  res.json({ ok: true, service: "perpustakaan-mini" });
});

if (process.env.NODE_ENV !== "test") {
  app.listen(port, () => {
    console.log(`perpustakaan-mini server listening on http://localhost:${port}`);
  });
}

export default app;
