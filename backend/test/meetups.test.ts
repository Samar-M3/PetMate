import { describe, test } from "node:test";
import assert from "node:assert/strict";
import { AppError } from "../src/middleware/errorHandler.ts";
import {
  validateAttendanceReport,
  validateCreateMeetup,
  validateRescheduleMeetup,
  validateRespondMeetup,
  validateRespondReschedule,
} from "../src/modules/meetups/meetup.validation.ts";
import {
  assertFutureScheduledAt,
  resolveAttendanceOutcome,
} from "../src/modules/meetups/meetup.service.ts";
import {
  createMeetupController,
  getMeetupByIdController,
  getUserMeetupsController,
  respondMeetupController,
} from "../src/modules/meetups/meetup.controller.ts";
import type { AuthenticatedRequest } from "../src/middleware/auth.middleware.ts";

describe("Meetups Validation & Business Rules", () => {
  const createMockReqResNext = (
    userOverrides?: any,
    params: any = {},
    body: any = {}
  ) => {
    const req: Partial<AuthenticatedRequest> = {
      headers: {},
      user: userOverrides,
      params,
      body,
    };
    const res: any = {
      statusCode: 200,
      status(code: number) {
        this.statusCode = code;
        return this;
      },
      json(data: any) {
        this.body = data;
        return this;
      },
    };
    let nextCalled = false;
    let nextError: any = null;
    const next = (err?: any) => {
      nextCalled = true;
      nextError = err;
    };
    return {
      req: req as AuthenticatedRequest,
      res,
      next,
      getStatus: () => ({ nextCalled, nextError }),
    };
  };

  test("validateCreateMeetup strips unknown fields (never trusts petId/status)", () => {
    const futureIso = new Date(Date.now() + 86_400_000).toISOString();
    const dto = validateCreateMeetup({
      matchId: "match-123",
      type: "SOCIAL",
      scheduledAt: futureIso,
      location: "Patan Durbar Park",
      petId: "spoofed-pet",
      status: "CONFIRMED",
    });

    assert.equal(dto.matchId, "match-123");
    assert.equal(dto.type, "SOCIAL");
    assert.equal(dto.location, "Patan Durbar Park");
    assert.equal((dto as any).petId, undefined);
    assert.equal((dto as any).status, undefined);
  });

  test("validateCreateMeetup rejects invalid type or short location", () => {
    assert.throws(
      () =>
        validateCreateMeetup({
          matchId: "match-1",
          type: "INVALID",
          scheduledAt: new Date(Date.now() + 86_400_000).toISOString(),
          location: "A",
        }),
      AppError
    );
  });

  test("assertFutureScheduledAt rejects past dates and accepts future dates", () => {
    const now = new Date("2026-12-02T12:00:00.000Z");
    assert.throws(
      () => assertFutureScheduledAt(new Date("2026-12-02T11:59:00.000Z"), now),
      AppError
    );
    assert.doesNotThrow(() =>
      assertFutureScheduledAt(new Date("2026-12-02T13:00:00.000Z"), now)
    );
  });

  test("resolveAttendanceOutcome requires both owners to confirm ATTENDED", () => {
    assert.equal(resolveAttendanceOutcome("ATTENDED", "PENDING"), null);
    assert.equal(resolveAttendanceOutcome("PENDING", "ATTENDED"), null);
    assert.equal(resolveAttendanceOutcome("ATTENDED", "ATTENDED"), "COMPLETED");
    assert.equal(resolveAttendanceOutcome("NO_SHOW", "ATTENDED"), "NO_SHOW");
    assert.equal(resolveAttendanceOutcome("PENDING", "NO_SHOW"), "NO_SHOW");
  });

  test("validateRespondMeetup & validateRespondReschedule validate actions", () => {
    assert.equal(validateRespondMeetup({ action: "ACCEPT" }).action, "ACCEPT");
    assert.equal(validateRespondMeetup({ action: "DECLINE" }).action, "DECLINE");
    assert.throws(() => validateRespondMeetup({ action: "MAYBE" }), AppError);

    const resDto = validateRespondReschedule({
      action: "ACCEPT",
      proposalId: "prop-1",
    });
    assert.equal(resDto.action, "ACCEPT");
    assert.equal(resDto.proposalId, "prop-1");
  });

  test("validateRescheduleMeetup and validateAttendanceReport enforce schemas", () => {
    const r = validateRescheduleMeetup({
      scheduledAt: new Date(Date.now() + 86_400_000).toISOString(),
      location: "Jawalakhel Park",
    });
    assert.equal(r.location, "Jawalakhel Park");

    assert.equal(validateAttendanceReport({ status: "ATTENDED" }).status, "ATTENDED");
    assert.throws(() => validateAttendanceReport({ status: "COMPLETED" }), AppError);
  });

  test("Meetup controllers reject unauthenticated requests with 401", async () => {
    for (const handler of [
      createMeetupController,
      getUserMeetupsController,
      getMeetupByIdController,
      respondMeetupController,
    ]) {
      const { req, res, next, getStatus } = createMockReqResNext(
        undefined,
        { id: "m-1" },
        {}
      );
      await handler(req, res, next);
      const { nextCalled, nextError } = getStatus();
      assert.equal(nextCalled, true);
      assert(nextError instanceof AppError);
      assert.equal(nextError.statusCode, 401);
    }
  });
});
