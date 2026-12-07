import prisma from "../../config/db.ts";
import bcrypt from "bcryptjs";
import { firebaseAuth } from "../../config/firebase.ts";
import { Role } from "../../generated/prisma/client.ts";
import { AppError } from "../../middleware/errorHandler.ts";
import type { CreateVeterinarianAccountInput } from "./veterinarians.validation.ts";

export const listVeterinarians = async () => {
  return prisma.veterinarian.findMany({
    orderBy: { createdAt: "desc" },
  });
};

export const findVetByUser = async (userId?: string) => {
  if (userId) {
    // First try: find veterinarian linked to this user via userId relation
    const vet = await prisma.veterinarian.findUnique({ where: { userId } });
    if (vet) return vet;

    // Second try: legacy fallback - find veterinarian where id matches userId
    // This handles cases where ensureVetUser created a user with id = veterinarian.id
    const vetById = await prisma.veterinarian.findFirst({ where: { id: userId } });
    if (vetById) return vetById;

    // Third try: find user and check their veterinarian relation
    // This handles cases where the userId is a Firebase UID or the user has a veterinarian relation
    const user = await prisma.user.findFirst({
      where: {
        OR: [{ id: userId }, { firebaseUid: userId }],
      },
      include: { veterinarian: true },
    });
    if (user?.veterinarian) return user.veterinarian;

    return null;
  }
  return null;
};

export const verifyVetPassword = async (vetId: string, password: string): Promise<boolean> => {
  const vet = await prisma.veterinarian.findUnique({ where: { id: vetId } });
  if (!vet || !vet.passwordHash) return false;
  return bcrypt.compare(password, vet.passwordHash);
};

export const findVetByEmail = async (email: string) => {
  return prisma.veterinarian.findFirst({ where: { email } });
};

/**
 * @deprecated This function creates duplicate User records when veterinarians log in via custom token.
 * The custom token flow (vetLogin) is deprecated. Veterinarians should use regular Firebase Auth login.
 * This function is kept for backward compatibility but should not be used for new logins.
 * 
 * Issues caused by this function:
 * 1. Creates a second User record with id = veterinarian.id (duplicate of original user)
 * 2. Causes profile mismatch when fetching veterinarian data via /veterinarians/me
 * 3. Breaks role validation because the new user may not have proper role setup
 */
export const ensureVetUser = async (vet: { id: string; email: string | null; name: string }) => {
  return prisma.user.upsert({
    where: { firebaseUid: vet.id },
    update: {
      role: "VETERINARIAN",
      isActive: true,
      onboardingCompleted: true,
      ...(vet.email ? { email: vet.email } : {}),
    },
    create: {
      id: vet.id,
      firebaseUid: vet.id,
      email: vet.email,
      role: "VETERINARIAN",
      isActive: true,
      onboardingCompleted: true,
      profile: {
        create: {
          fullName: vet.name,
        },
      },
    },
  });
};

export const createVeterinarianAccount = async (
  actorId: string,
  data: CreateVeterinarianAccountInput,
) => {
  const existingUser = await prisma.user.findFirst({
    where: { email: { equals: data.email, mode: "insensitive" } },
    select: { id: true },
  });
  if (existingUser) {
    throw new AppError("An account with this email already exists", 409);
  }

  let firebaseUser;
  try {
    firebaseUser = await firebaseAuth.createUser({
      email: data.email,
      password: data.password,
      displayName: data.name,
      emailVerified: false,
    });
  } catch (error: any) {
    if (error?.code === "auth/email-already-exists") {
      throw new AppError("An account with this email already exists", 409);
    }
    if (error?.code === "auth/invalid-password") {
      throw new AppError("Temporary password does not meet Firebase requirements", 400);
    }
    if (error?.code === "auth/invalid-email") {
      throw new AppError("A valid email address is required", 400);
    }
    throw new AppError("Could not create the veterinarian authentication account", 502);
  }

  try {
    const temporaryPasswordHash = await bcrypt.hash(data.password, 12);
    const created = await prisma.$transaction(async (tx) => {
      const user = await tx.user.create({
        data: {
          firebaseUid: firebaseUser.uid,
          email: data.email,
          role: Role.VETERINARIAN,
          isActive: true,
          onboardingCompleted: true,
          mustChangePassword: true,
          profile: { create: { fullName: data.name } },
          veterinarian: {
            create: {
              name: data.name,
              clinicName: data.clinicName,
              specialty: data.specialty,
              address: data.address,
              licenseNumber: data.licenseNumber || null,
              fee: data.fee,
              isVerified: true,
              isAcceptingBookings: data.isAcceptingBookings,
            },
          },
          passwordSetup: {
            create: { temporaryPasswordHash },
          },
        },
        include: { veterinarian: true },
      });

      await tx.adminAuditLog.create({
        data: {
          actorId,
          targetId: user.id,
          action: "CREATE_VETERINARIAN_ACCOUNT",
          newValue: `VETERINARIAN account created for ${data.email}`,
        },
      });

      return user.veterinarian;
    });

    if (!created) {
      throw new AppError("Veterinarian profile could not be created", 500);
    }

    return {
      veterinarian: created,
      account: { email: data.email, role: Role.VETERINARIAN, mustChangePassword: true },
    };
  } catch (error) {
    try {
      await firebaseAuth.deleteUser(firebaseUser.uid);
    } catch (cleanupError) {
      console.error(
        "[VeterinariansService] Could not roll back Firebase account after database failure:",
        cleanupError,
      );
    }
    throw error;
  }
};

export const updateVeterinarianRecord = async (
  id: string,
  data: {
    name?: string;
    clinicName?: string;
    specialty?: string;
    address?: string;
    fee?: number;
    isAcceptingBookings?: boolean;
  }
) => {
  return prisma.veterinarian.update({
    where: { id },
    data,
  });
};

export const updateVetSlotsRecord = async (
  id: string,
  availableSlots: string[],
  ownerId: string,
) => {
  const veterinarian = await prisma.veterinarian.findUnique({
    where: { id },
    select: { userId: true },
  });
  if (!veterinarian) throw new AppError("Veterinarian profile not found", 404);
  if (veterinarian.userId !== ownerId && veterinarian.userId !== null) {
    throw new AppError("You can only update your own availability", 403);
  }
  if (veterinarian.userId === null && id !== ownerId) {
    throw new AppError("You can only update your own availability", 403);
  }

  return prisma.veterinarian.update({
    where: { id },
    data: { availableSlots },
  });
};

export const deleteVeterinarian = async (id: string) => {
  return prisma.veterinarian.delete({ where: { id } });
};
