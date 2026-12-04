import type { Response, NextFunction } from "express";
import type { AuthenticatedRequest } from "../../middleware/auth.middleware.ts";
import { AppError } from "../../middleware/errorHandler.ts";
import { sendSuccess } from "../../utils/apiResponse.ts";
import {
  validateAttendanceReport,
  validateCancelMeetup,
  validateCreateMeetup,
  validateRescheduleMeetup,
  validateRespondMeetup,
  validateRespondReschedule,
} from "./meetup.validation.ts";
import {
  cancelMeetup,
  createMeetup,
  getMeetupById,
  getUserMeetups,
  proposeReschedule,
  reportAttendance,
  respondToMeetup,
  respondToReschedule,
} from "./meetup.service.ts";

function requireParamId(raw: string | string[] | undefined, label: string): string {
  const value = Array.isArray(raw) ? raw[0] : raw;
  if (!value || typeof value !== "string" || !value.trim()) {
    throw new AppError(`${label} is required`, 400);
  }
  return value.trim();
}

export const createMeetupController = async (
  req: AuthenticatedRequest,
  res: Response,
  next: NextFunction
): Promise<void> => {
  try {
    if (!req.user) {
      return next(new AppError("User not authenticated", 401));
    }
    const dto = validateCreateMeetup(req.body);
    const meetup = await createMeetup(req.user.id, dto);
    sendSuccess(res, {
      statusCode: 201,
      message: "Meetup invitation sent",
      data: { meetup },
    });
  } catch (error) {
    next(error);
  }
};

export const getUserMeetupsController = async (
  req: AuthenticatedRequest,
  res: Response,
  next: NextFunction
): Promise<void> => {
  try {
    if (!req.user) {
      return next(new AppError("User not authenticated", 401));
    }
    const meetups = await getUserMeetups(req.user.id);
    sendSuccess(res, {
      data: { meetups },
    });
  } catch (error) {
    next(error);
  }
};

export const getMeetupByIdController = async (
  req: AuthenticatedRequest,
  res: Response,
  next: NextFunction
): Promise<void> => {
  try {
    if (!req.user) {
      return next(new AppError("User not authenticated", 401));
    }
    const meetupId = requireParamId(req.params.id, "Meetup ID");
    const meetup = await getMeetupById(req.user.id, meetupId);
    sendSuccess(res, {
      data: { meetup },
    });
  } catch (error) {
    next(error);
  }
};

export const respondMeetupController = async (
  req: AuthenticatedRequest,
  res: Response,
  next: NextFunction
): Promise<void> => {
  try {
    if (!req.user) {
      return next(new AppError("User not authenticated", 401));
    }
    const meetupId = requireParamId(req.params.id, "Meetup ID");
    const { action } = validateRespondMeetup(req.body);
    const meetup = await respondToMeetup(req.user.id, meetupId, action);
    sendSuccess(res, {
      message:
        action === "ACCEPT"
          ? "Meetup confirmed"
          : "Meetup invitation declined",
      data: { meetup },
    });
  } catch (error) {
    next(error);
  }
};

export const proposeRescheduleController = async (
  req: AuthenticatedRequest,
  res: Response,
  next: NextFunction
): Promise<void> => {
  try {
    if (!req.user) {
      return next(new AppError("User not authenticated", 401));
    }
    const meetupId = requireParamId(req.params.id, "Meetup ID");
    const dto = validateRescheduleMeetup(req.body);
    const meetup = await proposeReschedule(req.user.id, meetupId, dto);
    sendSuccess(res, {
      message: "Reschedule proposal sent",
      data: { meetup },
    });
  } catch (error) {
    next(error);
  }
};

export const respondRescheduleController = async (
  req: AuthenticatedRequest,
  res: Response,
  next: NextFunction
): Promise<void> => {
  try {
    if (!req.user) {
      return next(new AppError("User not authenticated", 401));
    }
    const meetupId = requireParamId(req.params.id, "Meetup ID");
    const { action, proposalId } = validateRespondReschedule(req.body);
    const meetup = await respondToReschedule(
      req.user.id,
      meetupId,
      action,
      proposalId
    );
    sendSuccess(res, {
      message:
        action === "ACCEPT"
          ? "Reschedule accepted and meetup confirmed"
          : "Reschedule proposal declined",
      data: { meetup },
    });
  } catch (error) {
    next(error);
  }
};

export const cancelMeetupController = async (
  req: AuthenticatedRequest,
  res: Response,
  next: NextFunction
): Promise<void> => {
  try {
    if (!req.user) {
      return next(new AppError("User not authenticated", 401));
    }
    const meetupId = requireParamId(req.params.id, "Meetup ID");
    const { reason } = validateCancelMeetup(req.body);
    const meetup = await cancelMeetup(req.user.id, meetupId, reason);
    sendSuccess(res, {
      message: "Meetup cancelled",
      data: { meetup },
    });
  } catch (error) {
    next(error);
  }
};

export const reportAttendanceController = async (
  req: AuthenticatedRequest,
  res: Response,
  next: NextFunction
): Promise<void> => {
  try {
    if (!req.user) {
      return next(new AppError("User not authenticated", 401));
    }
    const meetupId = requireParamId(req.params.id, "Meetup ID");
    const { status } = validateAttendanceReport(req.body);
    const meetup = await reportAttendance(req.user.id, meetupId, status);
    sendSuccess(res, {
      message: "Attendance recorded",
      data: { meetup },
    });
  } catch (error) {
    next(error);
  }
};
