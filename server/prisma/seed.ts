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
  { title: "Bumi", author: "Tere Liye", genre: "Fantasi", copiesTotal: 2 },
  { title: "Rantau 1 Muara", author: "Ahmad Fuadi", genre: "Novel", copiesTotal: 1 },
  { title: "Ayat-Ayat Cinta", author: "Habiburrahman El Shirazy", genre: "Novel", copiesTotal: 2 },
  { title: "Cantik Itu Luka", author: "Eka Kurniawan", genre: "Novel Sejarah", copiesTotal: 1 },
  { title: "Pulang", author: "Leila S. Chudori", genre: "Novel", copiesTotal: 2 },
  { title: "Laut Bercerita", author: "Leila S. Chudori", genre: "Novel Sejarah", copiesTotal: 1 },
  { title: "Cara Berpikir Orang Miskin", author: "Armindo", genre: "Pengembangan Diri", copiesTotal: 1 },
  { title: "The Subtle Art of Not Giving a F*ck", author: "Mark Manson", genre: "Pengembangan Diri", copiesTotal: 2 },
  { title: "Rich Dad Poor Dad", author: "Robert T. Kiyosaki", genre: "Pengembangan Diri", copiesTotal: 2 },
  { title: "Naruto Vol. 1: Uzumaki Naruto", author: "Masashi Kishimoto", genre: "Fantasi", copiesTotal: 2 },
  { title: "One Piece Vol. 1: Romance Dawn", author: "Eiichiro Oda", genre: "Fantasi", copiesTotal: 2 },
  { title: "Doraemon Vol. 1", author: "Fujiko F. Fujio", genre: "Fantasi", copiesTotal: 3 },
  { title: "Kisah Tanah Jawa: Pocong Gundul", author: "Tim Konten Kisah Tanah Jawa", genre: "Misteri", copiesTotal: 1 },
  { title: "Danau Toba di Ujung Waktu", author: "Ivan Lanin", genre: "Misteri", copiesTotal: 1 },
  { title: "Sejarah Indonesia Modern", author: "M.C. Ricklefs", genre: "Sejarah", copiesTotal: 1 },
  { title: "Gajah Mada", author: "Hamka", genre: "Novel Sejarah", copiesTotal: 1 },
  { title: "Burung-Burung Manyar", author: "Y.B. Mangunwijaya", genre: "Novel", copiesTotal: 1 },
  { title: "Sitti Nurbaya", author: "Marah Rusli", genre: "Novel Klasik", copiesTotal: 1 },
  { title: "Salah Asuhan", author: "Abdul Muis", genre: "Novel Klasik", copiesTotal: 1 },
  { title: "Si Anak Pemberani", author: "Tere Liye", genre: "Fantasi", copiesTotal: 1 },
  { title: "Rumah Kaca", author: "Pramoedya Ananta Toer", genre: "Novel Sejarah", copiesTotal: 1 },
  { title: "7 Keajaiban Rezeki", author: "Ippho Santosa", genre: "Pengembangan Diri", copiesTotal: 2 },
];

async function main() {
  // Upsert by title instead of resetting the catalog: the live DB may hold
  // books with active loans, and Loan -> Book is Restrict, so a blanket
  // deleteMany would fail (and wipe loan history). Existing rows keep their
  // id (and loans); only author/genre/copiesTotal are refreshed.
  for (const book of books) {
    await prisma.book.upsert({
      where: { title: book.title },
      update: {
        author: book.author,
        genre: book.genre,
        copiesTotal: book.copiesTotal,
      },
      create: book,
    });
  }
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
