import type { Request, Response, NextFunction } from "express";
import type { AuthenticatedRequest } from "../../middleware/auth.middleware.ts";
import {
  listVeterinarians,
  findVetByUser,
  createVeterinarianAccount,
  updateVeterinarianRecord,
  updateVetSlotsRecord,
  deleteVeterinarian,
  verifyVetPassword,
  findVetByEmail,
  ensureVetUser,
} from "./veterinarians.service.ts";
import { sendSuccess } from "../../utils/apiResponse.ts";
import { AppError } from "../../middleware/errorHandler.ts";
import { firebaseAuth } from "../../config/firebase.ts";
import { validateCreateVeterinarianAccount } from "./veterinarians.validation.ts";

export const getVeterinarians = async (
  _req: Request,
  res: Response,
  next: NextFunction
): Promise<void> => {
  try {
    const veterinarians = await listVeterinarians();
    sendSuccess(res, {
      statusCode: 200,
      message: "Veterinarians retrieved successfully",
      data: { veterinarians },
    });
  } catch (error) {
    next(error);
  }
};

export const getMyVetProfile = async (
  req: AuthenticatedRequest,
  res: Response,
  next: NextFunction
): Promise<void> => {
  try {
    const userId = req.user?.id;
    const veterinarian = await findVetByUser(userId);
    if (!veterinarian) {
      return next(new AppError("Veterinarian profile not found", 404));
    }
    sendSuccess(res, {
      statusCode: 200,
      message: "Veterinarian profile retrieved successfully",
      data: { veterinarian },
    });
  } catch (error) {
    next(error);
  }
};

export const addVeterinarian = async (
  req: AuthenticatedRequest,
  res: Response,
  next: NextFunction
): Promise<void> => {
  try {
    if (!req.user) {
      return next(new AppError("Authentication required", 401));
    }

    const input = validateCreateVeterinarianAccount(req.body);
    const result = await createVeterinarianAccount(req.user.id, input);
    sendSuccess(res, {
      statusCode: 201,
      message: "Veterinarian account created. The veterinarian must set a new password at first login.",
      data: result,
    });
  } catch (error) {
    next(error);
  }
};

/**
 * @deprecated Veterinarians should use the regular login endpoint (/api/v1/auth/login)
 * This endpoint is kept for backward compatibility but will be removed.
 * The custom token flow creates duplicate User records and causes profile mismatches.
 */
export const vetLogin = async (
  req: Request,
  res: Response,
  next: NextFunction
): Promise<void> => {
  try {
    const { email, password } = req.body;
    if (!email || !password) {
      return next(new AppError("Email and password are required", 400));
    }

    const veterinarian = await findVetByEmail(email);
    if (!veterinarian) {
      return next(new AppError("Invalid email or password", 401));
    }

    const isValid = await verifyVetPassword(veterinarian.id, password);
    if (!isValid) {
      return next(new AppError("Invalid email or password", 401));
    }

    // DEPRECATED: Custom token flow creates duplicate users.
    // Veterinarians should use regular Firebase Auth email/password login.
    // This endpoint now returns the veterinarian data without a custom token.
    // The frontend should use the regular login flow instead.
    sendSuccess(res, {
      statusCode: 200,
      message: "Login successful. Please use the regular login page.",
      data: {
        veterinarian: {
          id: veterinarian.id,
          name: veterinarian.name,
          email: veterinarian.email,
          clinicName: veterinarian.clinicName,
          specialty: veterinarian.specialty,
          address: veterinarian.address,
          fee: veterinarian.fee,
          isVerified: veterinarian.isVerified,
          isAcceptingBookings: veterinarian.isAcceptingBookings,
          availableSlots: veterinarian.availableSlots,
        },
        deprecated: true,
        message: "Custom token login is deprecated. Use /api/v1/auth/login with email/password.",
      },
    });
  } catch (error) {
    next(error);
  }
};

export const updateVeterinarian = async (
  req: Request,
  res: Response,
  next: NextFunction
): Promise<void> => {
  try {
    const { id } = req.params;
    const veterinarian = await updateVeterinarianRecord(id as string, req.body);
    sendSuccess(res, {
      statusCode: 200,
      message: "Veterinarian updated successfully",
      data: { veterinarian },
    });
  } catch (error) {
    next(error);
  }
};

export const updateVetSlots = async (
  req: AuthenticatedRequest,
  res: Response,
  next: NextFunction
): Promise<void> => {
  try {
    if (!req.user) {
      return next(new AppError("Authentication required", 401));
    }
    const { id } = req.params;
    const { availableSlots } = req.body;
    if (!Array.isArray(availableSlots) || availableSlots.some((slot) => typeof slot !== "string")) {
      return next(new AppError("availableSlots must be an array of strings", 400));
    }
    const veterinarian = await updateVetSlotsRecord(
      id as string,
      availableSlots,
      req.user.id,
    );
    sendSuccess(res, {
      statusCode: 200,
      message: "Veterinarian slots updated successfully",
      data: { veterinarian },
    });
  } catch (error) {
    next(error);
  }
};

export const removeVeterinarian = async (
  req: Request,
  res: Response,
  next: NextFunction
): Promise<void> => {
  try {
    const { id } = req.params;
    await deleteVeterinarian(id as string);
    sendSuccess(res, {
      statusCode: 200,
      message: "Veterinarian deleted successfully",
      data: null,
    });
  } catch (error) {
    next(error);
  }
};
