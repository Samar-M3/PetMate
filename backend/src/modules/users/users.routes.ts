import { Router } from "express";
import {
  initializeUser,
  changeInitialVeterinarianPassword,
  getMe,
  getPublicUser,
  updateMe,
  uploadAvatar,
  getStatus,
  applyRole,
  blockUserController,
} from "./users.controller.ts";
import {
  authenticateFirebase,
  authenticateOptionalFirebase,
  requireInitializedUser,
  requirePasswordSetupComplete,
} from "../../middleware/auth.middleware.ts";
import { handleSingleImageUpload } from "../../middleware/upload.middleware.ts";

const router = Router();

// 1. Check onboarding status (optional authentication - works with or without token)
router.get("/onboarding-status", authenticateOptionalFirebase, getStatus);

// Protected with Firebase authentication (applies to all routes below)
router.use(authenticateFirebase);

// 2. Initialize user record
router.post("/initialize", requirePasswordSetupComplete, initializeUser);
router.post("/me/initial-password", requireInitializedUser, changeInitialVeterinarianPassword);

// 3. User details and profile updates (requires initialized user)
router.get("/me", requireInitializedUser, getMe);
router.get("/:id/public", requireInitializedUser, requirePasswordSetupComplete, getPublicUser);
router.put("/me", requireInitializedUser, requirePasswordSetupComplete, updateMe);

// 4. User avatar upload (multipart field name: "image")
router.post(
  "/me/avatar",
  requireInitializedUser,
  requirePasswordSetupComplete,
  handleSingleImageUpload("image"),
  uploadAvatar
);

// 5. Submit role application (e.g. SELLER, VETERINARIAN)
router.post("/apply-role", requireInitializedUser, requirePasswordSetupComplete, applyRole);

// 6. Block user
router.post("/:id/block", requireInitializedUser, requirePasswordSetupComplete, blockUserController);

export default router;
