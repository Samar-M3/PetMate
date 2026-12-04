import { Router } from "express";
import {
  authenticateFirebase,
  requireInitializedUser,
} from "../../middleware/auth.middleware.ts";
import {
  cancelMeetupController,
  createMeetupController,
  getMeetupByIdController,
  getUserMeetupsController,
  proposeRescheduleController,
  reportAttendanceController,
  respondMeetupController,
  respondRescheduleController,
} from "./meetup.controller.ts";

const router = Router();

router.use(authenticateFirebase);
router.use(requireInitializedUser);

router.post("/", createMeetupController);
router.get("/", getUserMeetupsController);
router.get("/:id", getMeetupByIdController);
router.patch("/:id/respond", respondMeetupController);
router.post("/:id/reschedule", proposeRescheduleController);
router.patch("/:id/reschedule/respond", respondRescheduleController);
router.patch("/:id/cancel", cancelMeetupController);
router.patch("/:id/attendance", reportAttendanceController);

export default router;
