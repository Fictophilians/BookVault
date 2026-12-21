import { PrismaClient } from "@prisma/client";

const prisma = new PrismaClient();

const books = [
  { title: "Laskar Pelangi", author: "Andrea Hirata", genre: "Novel", copiesTotal: 3 },
  { title: "Bumi Manusia", author: "Pramoedya Ananta Toer", genre: "Novel Sejarah", copiesTotal: 2 },
  { title: "Negeri 5 Menara", author: "Ahmad Fuadi", genre: "Novel", copiesTotal: 2 },
  { title: "Filosofi Teras", author: "Henry Manampiring", genre: "Pengembangan Diri", copiesTotal: 2 },
  { title: "Sapiens", author: "Yuval Noah Harari", genre: "Sejarah", copiesTotal: 1 },
  { title: "Atomic Habits", author: "James Clear", genre: "Pengembangan Diri", copiesTotal: 2 },
  { title: "Harry Potter dan Batu Bertuah", author: "J.K. Rowling", genre: "Fantasi", copiesTotal: 1 },
  { title: "Petualangan Sherlock Holmes", author: "Arthur Conan Doyle", genre: "Misteri", copiesTotal: 1 },
];

async function main() {
  // Seed data is dev/demo content: reset the catalog before inserting.
  await prisma.book.deleteMany();
  await prisma.book.createMany({ data: books });
  console.log(`Seeded ${books.length} books.`);
}

main()
  .catch((error) => {
    console.error(error);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
