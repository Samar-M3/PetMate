import Joi from "joi";
import { AppError } from "../../middleware/errorHandler.ts";
import type {
  MeetupAttendanceStatus,
  MeetupType,
} from "../../generated/prisma/client.ts";

export interface CreateMeetupDTO {
  matchId: string;
  type: MeetupType;
  scheduledAt: Date;
  location: string;
  locationDetails?: string;
  notes?: string;
}

export interface RespondMeetupDTO {
  action: "ACCEPT" | "DECLINE";
}

export interface RescheduleMeetupDTO {
  scheduledAt: Date;
  location?: string;
  locationDetails?: string;
  reason?: string;
}

export interface RespondRescheduleDTO {
  action: "ACCEPT" | "DECLINE";
  proposalId?: string;
}

export interface CancelMeetupDTO {
  reason?: string;
}

export interface ReportAttendanceDTO {
  status: Extract<MeetupAttendanceStatus, "ATTENDED" | "NO_SHOW">;
}

function validateWithSchema<T>(schema: Joi.ObjectSchema<T>, data: unknown): T {
  const { error, value } = schema.validate(data ?? {}, {
    abortEarly: false,
    stripUnknown: true,
  });
  if (error) {
    const messages = error.details.map((d) => d.message);
    throw new AppError(messages.join("; "), 400);
  }
  return value;
}

const createMeetupSchema = Joi.object<CreateMeetupDTO>({
  matchId: Joi.string().trim().min(1).required().messages({
    "any.required": "Match ID is required",
    "string.empty": "Match ID is required",
  }),
  type: Joi.string()
    .valid("SOCIAL", "COMPATIBILITY", "BREEDING")
    .required()
    .messages({
      "any.only": "Meetup type must be SOCIAL, COMPATIBILITY, or BREEDING",
      "any.required": "Meetup type is required",
    }),
  scheduledAt: Joi.date().iso().required().messages({
    "date.format": "scheduledAt must be a valid ISO-8601 date/time",
    "any.required": "Scheduled date and time are required",
  }),
  location: Joi.string().trim().min(2).max(200).required().messages({
    "string.min": "Meeting location must be at least 2 characters",
    "string.max": "Meeting location cannot exceed 200 characters",
    "any.required": "Meeting location is required",
  }),
  locationDetails: Joi.string().trim().max(400).allow("", null).optional(),
  notes: Joi.string().trim().max(1000).allow("", null).optional(),
});

const respondMeetupSchema = Joi.object<RespondMeetupDTO>({
  action: Joi.string().valid("ACCEPT", "DECLINE").required().messages({
    "any.only": "Action must be ACCEPT or DECLINE",
    "any.required": "Action is required",
  }),
});

const rescheduleMeetupSchema = Joi.object<RescheduleMeetupDTO>({
  scheduledAt: Joi.date().iso().required().messages({
    "date.format": "scheduledAt must be a valid ISO-8601 date/time",
    "any.required": "Proposed date and time are required",
  }),
  location: Joi.string().trim().min(2).max(200).optional(),
  locationDetails: Joi.string().trim().max(400).allow("", null).optional(),
  reason: Joi.string().trim().max(500).allow("", null).optional(),
});

const respondRescheduleSchema = Joi.object<RespondRescheduleDTO>({
  action: Joi.string().valid("ACCEPT", "DECLINE").required().messages({
    "any.only": "Action must be ACCEPT or DECLINE",
    "any.required": "Action is required",
  }),
  proposalId: Joi.string().trim().min(1).optional(),
});

const cancelMeetupSchema = Joi.object<CancelMeetupDTO>({
  reason: Joi.string().trim().max(500).allow("", null).optional(),
});

const attendanceMeetupSchema = Joi.object<ReportAttendanceDTO>({
  status: Joi.string().valid("ATTENDED", "NO_SHOW").required().messages({
    "any.only": "Attendance status must be ATTENDED or NO_SHOW",
    "any.required": "Attendance status is required",
  }),
});

export const validateCreateMeetup = (data: unknown): CreateMeetupDTO =>
  validateWithSchema(createMeetupSchema, data);

export const validateRespondMeetup = (data: unknown): RespondMeetupDTO =>
  validateWithSchema(respondMeetupSchema, data);

export const validateRescheduleMeetup = (data: unknown): RescheduleMeetupDTO =>
  validateWithSchema(rescheduleMeetupSchema, data);

export const validateRespondReschedule = (data: unknown): RespondRescheduleDTO =>
  validateWithSchema(respondRescheduleSchema, data);

export const validateCancelMeetup = (data: unknown): CancelMeetupDTO =>
  validateWithSchema(cancelMeetupSchema, data);

export const validateAttendanceReport = (data: unknown): ReportAttendanceDTO =>
  validateWithSchema(attendanceMeetupSchema, data);
