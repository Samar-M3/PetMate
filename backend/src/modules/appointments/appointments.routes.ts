import { Router } from "express";
import {
  getAppointments,
  bookAppointment,
  updateStatus,
  getBookedSlotsHandler,
} from "./appointments.controller.ts";
import {
  authenticateFirebase,
  requireInitializedUser,
  requirePasswordSetupComplete,
  requireRole,
  Role,
} from "../../middleware/auth.middleware.ts";
import { cacheMiddlewares } from "../../middleware/cache.middleware.ts";

const router = Router();

router.use(authenticateFirebase);
router.use(requireInitializedUser);
router.use(requirePasswordSetupComplete);

router.get("/", cacheMiddlewares.appointments, getAppointments);
router.post("/", bookAppointment);
router.patch("/:id/status", requireRole(Role.VETERINARIAN, Role.ADMIN), updateStatus);
router.get("/booked-slots", getBookedSlotsHandler);

export default router;
