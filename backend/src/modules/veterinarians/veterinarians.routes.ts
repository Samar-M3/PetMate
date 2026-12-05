import { Router } from "express";
import {
  getVeterinarians,
  getMyVetProfile,
  addVeterinarian,
  updateVeterinarian,
  updateVetSlots,
  removeVeterinarian,
  vetLogin,
} from "./veterinarians.controller.ts";
import {
  authenticateAdmin,
  authenticateFirebase,
  requireInitializedUser,
  requireRole,
  requirePasswordSetupComplete,
  Role,
} from "../../middleware/auth.middleware.ts";

const router = Router();

// Public / User read
router.get("/", getVeterinarians);
router.get("/me", authenticateFirebase, requireInitializedUser, requirePasswordSetupComplete, requireRole(Role.VETERINARIAN), getMyVetProfile);
router.patch("/:id/slots", authenticateFirebase, requireInitializedUser, requirePasswordSetupComplete, requireRole(Role.VETERINARIAN), updateVetSlots);

// Vet login (public) - DEPRECATED: Use regular login instead
router.post("/login", vetLogin);

// Admin-only management
router.post(
  "/",
  authenticateAdmin,
  requireInitializedUser,
  requireRole(Role.ADMIN),
  addVeterinarian
);

router.patch(
  "/:id",
  authenticateAdmin,
  requireInitializedUser,
  requireRole(Role.ADMIN),
  updateVeterinarian
);

router.delete(
  "/:id",
  authenticateAdmin,
  requireInitializedUser,
  requireRole(Role.ADMIN),
  removeVeterinarian
);

export default router;
