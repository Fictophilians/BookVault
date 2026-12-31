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
  updateName(id: string, name: string): Promise<User>;
  updatePassword(id: string, passwordHash: string): Promise<User>;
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
  async updateName(id: string, name: string) {
    return prisma.user.update({ where: { id }, data: { name } });
  },
  async updatePassword(id: string, passwordHash: string) {
    return prisma.user.update({ where: { id }, data: { passwordHash } });
  },
};
