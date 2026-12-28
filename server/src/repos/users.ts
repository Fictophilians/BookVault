import type { User } from "@prisma/client";
import { prisma } from "../config/db.ts";

export interface NewUser {
  name: string;
  email: string;
  passwordHash: string;
}

export interface UserRepo {
  create(data: NewUser): Promise<User>;
  findByEmail(email: string): Promise<User | null>;
  findById(id: string): Promise<User | null>;
  setAvatar(id: string, avatarUrl: string | null): Promise<User>;
}

export const prismaUserRepo: UserRepo = {
  async create(data: NewUser) {
    return prisma.user.create({ data });
  },
  async findByEmail(email: string) {
    return prisma.user.findUnique({ where: { email } });
  },
  async findById(id: string) {
    return prisma.user.findUnique({ where: { id } });
  },
  async setAvatar(id: string, avatarUrl: string | null) {
    return prisma.user.update({ where: { id }, data: { avatarUrl } });
  },
};
