import prisma from "../../config/db.ts";
import { AppError } from "../../middleware/errorHandler.ts";
import { NotificationService } from "../../services/notification.service.ts";
import type {
  MeetupAttendanceStatus,
  MeetupStatus,
  MeetupType,
} from "../../generated/prisma/client.ts";
import type {
  CreateMeetupDTO,
  RescheduleMeetupDTO,
} from "./meetup.validation.ts";

// ---------------------------------------------------------------------------
// Pure Helpers (unit-testable without database)
// ---------------------------------------------------------------------------

export function assertFutureScheduledAt(
  scheduledAt: Date,
  now: Date = new Date()
): void {
  if (Number.isNaN(scheduledAt.getTime())) {
    throw new AppError("Invalid scheduled date/time", 400);
  }
  if (scheduledAt.getTime() <= now.getTime()) {
    throw new AppError(
      "Scheduled meetup date and time must be in the future",
      400
    );
  }
}

export function resolveAttendanceOutcome(
  statusA: MeetupAttendanceStatus,
  statusB: MeetupAttendanceStatus
): MeetupStatus | null {
  if (statusA === "NO_SHOW" || statusB === "NO_SHOW") {
    return "NO_SHOW";
  }
  if (statusA === "ATTENDED" && statusB === "ATTENDED") {
    return "COMPLETED";
  }
  return null;
}

const MEETUP_TYPE_LABELS: Record<MeetupType, string> = {
  SOCIAL: "Social Meetup",
  COMPATIBILITY: "Compatibility Meetup",
  BREEDING: "Breeding Meetup",
};

const meetupInclude = {
  participants: {
    include: {
      user: {
        select: {
          id: true,
          email: true,
          profile: {
            select: {
              fullName: true,
              avatarUrl: true,
              imageUrl: true,
              city: true,
            },
          },
        },
      },
      pet: {
        select: {
          id: true,
          name: true,
          animalType: true,
          breed: true,
          gender: true,
          imageUrl: true,
          images: {
            take: 1,
            select: { imageUrl: true },
          },
        },
      },
    },
  },
  proposals: {
    orderBy: { createdAt: "desc" as const },
    include: {
      proposedBy: {
        select: {
          id: true,
          profile: { select: { fullName: true } },
        },
      },
    },
  },
};

function formatMeetupResponse(meetup: any, callerUserId: string) {
  const myParticipant = meetup.participants.find(
    (p: any) => p.userId === callerUserId
  );
  const otherParticipant = meetup.participants.find(
    (p: any) => p.userId !== callerUserId
  );

  const mapParticipant = (p: any) => {
    if (!p) return null;
    const petImg =
      p.pet?.imageUrl ||
      (Array.isArray(p.pet?.images) && p.pet.images[0]?.imageUrl) ||
      null;
    const ownerAvatar =
      p.user?.profile?.avatarUrl || p.user?.profile?.imageUrl || null;
    return {
      id: p.id,
      userId: p.userId,
      petId: p.petId,
      role: p.role,
      responseStatus: p.responseStatus,
      respondedAt: p.respondedAt,
      attendanceStatus: p.attendanceStatus,
      attendanceReportedAt: p.attendanceReportedAt,
      ownerName:
        p.user?.profile?.fullName ||
        p.user?.email?.split("@")[0] ||
        "Pet Owner",
      ownerAvatarUrl: ownerAvatar,
      ownerCity: p.user?.profile?.city || null,
      pet: {
        id: p.pet?.id || p.petId,
        name: p.pet?.name || "Pet",
        animalType: p.pet?.animalType || null,
        breed: p.pet?.breed || null,
        gender: p.pet?.gender || null,
        imageUrl: petImg,
      },
    };
  };

  return {
    id: meetup.id,
    matchId: meetup.matchId,
    proposerId: meetup.proposerId,
    type: meetup.type,
    status: meetup.status,
    scheduledAt: meetup.scheduledAt,
    location: meetup.location,
    locationDetails: meetup.locationDetails,
    notes: meetup.notes,
    activeProposalId: meetup.activeProposalId,
    cancelledBy: meetup.cancelledBy,
    cancelledAt: meetup.cancelledAt,
    cancelReason: meetup.cancelReason,
    createdAt: meetup.createdAt,
    updatedAt: meetup.updatedAt,
    myParticipant: mapParticipant(myParticipant),
    otherParticipant: mapParticipant(otherParticipant),
    proposals: (meetup.proposals || []).map((pr: any) => ({
      id: pr.id,
      meetupId: pr.meetupId,
      proposedById: pr.proposedById,
      proposedByName: pr.proposedBy?.profile?.fullName || "Pet Owner",
      proposedScheduledAt: pr.proposedScheduledAt,
      proposedLocation: pr.proposedLocation,
      proposedLocationDetails: pr.proposedLocationDetails,
      reason: pr.reason,
      status: pr.status,
      respondedById: pr.respondedById,
      respondedAt: pr.respondedAt,
      createdAt: pr.createdAt,
    })),
  };
}

async function notifyMeetupUser(
  recipientUserId: string,
  params: {
    meetupId: string;
    type: string;
    title: string;
    body: string;
    senderAvatar?: string | null;
    collapseSuffix: string;
  }
): Promise<void> {
  try {
    await NotificationService.sendToUser(recipientUserId, {
      category: "meetups",
      type: params.type,
      title: params.title,
      body: params.body,
      data: {
        route: `/meetups/${params.meetupId}`,
        meetupId: params.meetupId,
        ...(params.senderAvatar ? { senderAvatar: params.senderAvatar } : {}),
      },
      collapseKey: `meetup_${params.meetupId}_${params.collapseSuffix}`,
    });
  } catch (err) {
    console.error("[MeetupService] Notification dispatch error:", err);
  }
}

// ---------------------------------------------------------------------------
// Service Operations
// ---------------------------------------------------------------------------

export async function createMeetup(userId: string, input: CreateMeetupDTO) {
  assertFutureScheduledAt(input.scheduledAt);

  const match = await prisma.match.findUnique({
    where: { id: input.matchId },
    include: {
      petA: {
        include: {
          user: { include: { profile: true } },
          images: { take: 1 },
        },
      },
      petB: {
        include: {
          user: { include: { profile: true } },
          images: { take: 1 },
        },
      },
    },
  });

  if (!match) {
    throw new AppError("Match not found", 404);
  }

  if (match.status !== "ACTIVE") {
    throw new AppError(
      "Cannot schedule a meetup for an inactive or ended match",
      400
    );
  }

  const isPetAOwner = match.petA?.userId === userId;
  const isPetBOwner = match.petB?.userId === userId;

  if (!isPetAOwner && !isPetBOwner) {
    throw new AppError("You are not a participant in this match", 403);
  }

  if (!match.petA || !match.petB || match.petA.userId === match.petB.userId) {
    throw new AppError("Invalid match pet or owner relationship", 400);
  }

  const proposerPet = isPetAOwner ? match.petA : match.petB;
  const recipientPet = isPetAOwner ? match.petB : match.petA;
  const recipientUserId = recipientPet.userId;
  const now = new Date();

  const meetup = await prisma.$transaction(async (tx) => {
    const created = await tx.meetup.create({
      data: {
        matchId: match.id,
        proposerId: userId,
        type: input.type,
        status: "PENDING",
        scheduledAt: input.scheduledAt,
        location: input.location.trim(),
        locationDetails: input.locationDetails?.trim() || null,
        notes: input.notes?.trim() || null,
        participants: {
          create: [
            {
              userId,
              petId: proposerPet.id,
              role: "PROPOSER",
              responseStatus: "ACCEPTED",
              respondedAt: now,
            },
            {
              userId: recipientUserId,
              petId: recipientPet.id,
              role: "RECIPIENT",
              responseStatus: "PENDING",
            },
          ],
        },
      },
      include: meetupInclude,
    });

    return created;
  });

  const proposerPetImg =
    proposerPet.imageUrl || proposerPet.images?.[0]?.imageUrl || null;
  const typeLabel = MEETUP_TYPE_LABELS[input.type];

  await notifyMeetupUser(recipientUserId, {
    meetupId: meetup.id,
    type: "meetup_invitation",
    title: "New Meetup Invitation",
    body: `${proposerPet.name} invited ${recipientPet.name} to a ${typeLabel} at ${meetup.location}.`,
    senderAvatar: proposerPetImg,
    collapseSuffix: "invite",
  });

  return formatMeetupResponse(meetup, userId);
}

export async function getUserMeetups(userId: string) {
  const meetups = await prisma.meetup.findMany({
    where: {
      participants: {
        some: { userId },
      },
    },
    include: meetupInclude,
    orderBy: { scheduledAt: "asc" },
  });

  return meetups.map((m) => formatMeetupResponse(m, userId));
}

export async function getMeetupById(userId: string, meetupId: string) {
  const meetup = await prisma.meetup.findUnique({
    where: { id: meetupId },
    include: meetupInclude,
  });

  if (!meetup) {
    throw new AppError("Meetup not found", 404);
  }

  const isParticipant = meetup.participants.some((p) => p.userId === userId);
  if (!isParticipant) {
    throw new AppError("You are not authorized to view this meetup", 403);
  }

  return formatMeetupResponse(meetup, userId);
}

export async function respondToMeetup(
  userId: string,
  meetupId: string,
  action: "ACCEPT" | "DECLINE"
) {
  const now = new Date();

  const updated = await prisma.$transaction(async (tx) => {
    const meetup = await tx.meetup.findUnique({
      where: { id: meetupId },
      include: meetupInclude,
    });

    if (!meetup) {
      throw new AppError("Meetup not found", 404);
    }

    const callerParticipant = meetup.participants.find(
      (p) => p.userId === userId
    );
    if (!callerParticipant) {
      throw new AppError("You are not a participant in this meetup", 403);
    }

    if (meetup.status !== "PENDING") {
      throw new AppError(
        `Cannot respond to a meetup with status ${meetup.status}`,
        409
      );
    }

    if (callerParticipant.responseStatus !== "PENDING") {
      throw new AppError(
        "You have already responded to this meetup invitation",
        409
      );
    }

    const nextResponse = action === "ACCEPT" ? "ACCEPTED" : "DECLINED";
    const participantUpdate = await tx.meetupParticipant.updateMany({
      where: {
        id: callerParticipant.id,
        responseStatus: "PENDING",
      },
      data: {
        responseStatus: nextResponse,
        respondedAt: now,
      },
    });

    if (participantUpdate.count === 0) {
      throw new AppError("Meetup response was already recorded", 409);
    }

    const nextMeetupStatus: MeetupStatus =
      action === "ACCEPT" ? "CONFIRMED" : "DECLINED";

    const meetupUpdate = await tx.meetup.updateMany({
      where: {
        id: meetupId,
        status: "PENDING",
      },
      data: {
        status: nextMeetupStatus,
      },
    });

    if (meetupUpdate.count === 0) {
      throw new AppError("Meetup status changed concurrently", 409);
    }

    return tx.meetup.findUniqueOrThrow({
      where: { id: meetupId },
      include: meetupInclude,
    });
  });

  const callerPart = updated.participants.find((p) => p.userId === userId)!;
  const otherPart = updated.participants.find((p) => p.userId !== userId)!;
  const callerPetImg =
    callerPart.pet?.imageUrl || callerPart.pet?.images?.[0]?.imageUrl || null;
  const otherPetImg =
    otherPart.pet?.imageUrl || otherPart.pet?.images?.[0]?.imageUrl || null;

  if (action === "ACCEPT") {
    await Promise.all([
      notifyMeetupUser(otherPart.userId, {
        meetupId: updated.id,
        type: "meetup_accepted",
        title: "Meetup Confirmed!",
        body: `${callerPart.pet.name} accepted your meetup at ${updated.location}.`,
        senderAvatar: callerPetImg,
        collapseSuffix: "confirmed",
      }),
      notifyMeetupUser(callerPart.userId, {
        meetupId: updated.id,
        type: "meetup_confirmed",
        title: "Meetup Confirmed!",
        body: `Your meetup with ${otherPart.pet.name} at ${updated.location} is confirmed.`,
        senderAvatar: otherPetImg,
        collapseSuffix: "confirmed_self",
      }),
    ]);
  } else {
    await notifyMeetupUser(otherPart.userId, {
      meetupId: updated.id,
      type: "meetup_declined",
      title: "Meetup Declined",
      body: `${callerPart.pet.name}'s owner declined the meetup invitation.`,
      senderAvatar: callerPetImg,
      collapseSuffix: "declined",
    });
  }

  return formatMeetupResponse(updated, userId);
}

export async function proposeReschedule(
  userId: string,
  meetupId: string,
  input: RescheduleMeetupDTO
) {
  assertFutureScheduledAt(input.scheduledAt);
  const now = new Date();

  const updated = await prisma.$transaction(async (tx) => {
    const meetup = await tx.meetup.findUnique({
      where: { id: meetupId },
      include: meetupInclude,
    });

    if (!meetup) {
      throw new AppError("Meetup not found", 404);
    }

    const callerPart = meetup.participants.find((p) => p.userId === userId);
    const otherPart = meetup.participants.find((p) => p.userId !== userId);
    if (!callerPart || !otherPart) {
      throw new AppError("You are not a participant in this meetup", 403);
    }

    if (
      meetup.status !== "PENDING" &&
      meetup.status !== "CONFIRMED" &&
      meetup.status !== "RESCHEDULE_REQUESTED"
    ) {
      throw new AppError(
        `Cannot reschedule a meetup with status ${meetup.status}`,
        409
      );
    }

    // Supersede any older pending proposals so they cannot be accepted later
    await tx.meetupRescheduleProposal.updateMany({
      where: {
        meetupId,
        status: "PENDING",
      },
      data: {
        status: "DECLINED",
        respondedAt: now,
      },
    });

    const proposal = await tx.meetupRescheduleProposal.create({
      data: {
        meetupId,
        proposedById: userId,
        proposedScheduledAt: input.scheduledAt,
        proposedLocation: input.location?.trim() || meetup.location,
        proposedLocationDetails:
          input.locationDetails !== undefined
            ? input.locationDetails?.trim() || null
            : meetup.locationDetails,
        reason: input.reason?.trim() || null,
        status: "PENDING",
      },
    });

    await tx.meetupParticipant.update({
      where: { id: callerPart.id },
      data: { responseStatus: "ACCEPTED", respondedAt: now },
    });

    await tx.meetupParticipant.update({
      where: { id: otherPart.id },
      data: { responseStatus: "RESCHEDULE_REQUESTED", respondedAt: null },
    });

    await tx.meetup.update({
      where: { id: meetupId },
      data: {
        status: "RESCHEDULE_REQUESTED",
        activeProposalId: proposal.id,
      },
    });

    return tx.meetup.findUniqueOrThrow({
      where: { id: meetupId },
      include: meetupInclude,
    });
  });

  const callerPart = updated.participants.find((p) => p.userId === userId)!;
  const otherPart = updated.participants.find((p) => p.userId !== userId)!;
  const callerPetImg =
    callerPart.pet?.imageUrl || callerPart.pet?.images?.[0]?.imageUrl || null;

  await notifyMeetupUser(otherPart.userId, {
    meetupId: updated.id,
    type: "meetup_reschedule_proposed",
    title: "New Meetup Time Suggested",
    body: `${callerPart.pet.name}'s owner suggested a new date/time for your meetup.`,
    senderAvatar: callerPetImg,
    collapseSuffix: `reschedule_${updated.activeProposalId}`,
  });

  return formatMeetupResponse(updated, userId);
}

export async function respondToReschedule(
  userId: string,
  meetupId: string,
  action: "ACCEPT" | "DECLINE",
  proposalId?: string
) {
  const now = new Date();

  const updated = await prisma.$transaction(async (tx) => {
    const meetup = await tx.meetup.findUnique({
      where: { id: meetupId },
      include: meetupInclude,
    });

    if (!meetup) {
      throw new AppError("Meetup not found", 404);
    }

    const callerPart = meetup.participants.find((p) => p.userId === userId);
    if (!callerPart) {
      throw new AppError("You are not a participant in this meetup", 403);
    }

    if (meetup.status !== "RESCHEDULE_REQUESTED" || !meetup.activeProposalId) {
      throw new AppError(
        "There is no pending reschedule proposal for this meetup",
        409
      );
    }

    if (proposalId && proposalId !== meetup.activeProposalId) {
      throw new AppError(
        "This reschedule proposal is outdated and can no longer be accepted",
        409
      );
    }

    const proposal = await tx.meetupRescheduleProposal.findUnique({
      where: { id: meetup.activeProposalId },
    });

    if (!proposal || proposal.status !== "PENDING") {
      throw new AppError(
        "This reschedule proposal is no longer pending",
        409
      );
    }

    if (proposal.proposedById === userId) {
      throw new AppError(
        "You cannot respond to your own reschedule proposal",
        403
      );
    }

    const nextProposalStatus = action === "ACCEPT" ? "ACCEPTED" : "DECLINED";
    const proposalUpdate = await tx.meetupRescheduleProposal.updateMany({
      where: {
        id: proposal.id,
        status: "PENDING",
      },
      data: {
        status: nextProposalStatus,
        respondedById: userId,
        respondedAt: now,
      },
    });

    if (proposalUpdate.count === 0) {
      throw new AppError("Reschedule proposal was already responded to", 409);
    }

    if (action === "ACCEPT") {
      assertFutureScheduledAt(proposal.proposedScheduledAt, now);

      await tx.meetupParticipant.updateMany({
        where: { meetupId },
        data: { responseStatus: "ACCEPTED", respondedAt: now },
      });

      await tx.meetup.update({
        where: { id: meetupId },
        data: {
          status: "CONFIRMED",
          scheduledAt: proposal.proposedScheduledAt,
          location: proposal.proposedLocation,
          locationDetails: proposal.proposedLocationDetails,
          activeProposalId: null,
        },
      });
    } else {
      await tx.meetupParticipant.update({
        where: { id: callerPart.id },
        data: { responseStatus: "DECLINED", respondedAt: now },
      });

      await tx.meetup.update({
        where: { id: meetupId },
        data: {
          status: "DECLINED",
          activeProposalId: null,
        },
      });
    }

    return tx.meetup.findUniqueOrThrow({
      where: { id: meetupId },
      include: meetupInclude,
    });
  });

  const callerPart = updated.participants.find((p) => p.userId === userId)!;
  const otherPart = updated.participants.find((p) => p.userId !== userId)!;
  const callerPetImg =
    callerPart.pet?.imageUrl || callerPart.pet?.images?.[0]?.imageUrl || null;
  const otherPetImg =
    otherPart.pet?.imageUrl || otherPart.pet?.images?.[0]?.imageUrl || null;

  if (action === "ACCEPT") {
    await Promise.all([
      notifyMeetupUser(otherPart.userId, {
        meetupId: updated.id,
        type: "meetup_reschedule_accepted",
        title: "Reschedule Accepted!",
        body: `${callerPart.pet.name} accepted your new meetup time at ${updated.location}.`,
        senderAvatar: callerPetImg,
        collapseSuffix: "reschedule_accepted",
      }),
      notifyMeetupUser(callerPart.userId, {
        meetupId: updated.id,
        type: "meetup_confirmed",
        title: "Meetup Confirmed!",
        body: `Your rescheduled meetup with ${otherPart.pet.name} is confirmed.`,
        senderAvatar: otherPetImg,
        collapseSuffix: "reschedule_confirmed_self",
      }),
    ]);
  } else {
    await notifyMeetupUser(otherPart.userId, {
      meetupId: updated.id,
      type: "meetup_declined",
      title: "Reschedule Declined",
      body: `${callerPart.pet.name}'s owner declined the proposed meetup time.`,
      senderAvatar: callerPetImg,
      collapseSuffix: "reschedule_declined",
    });
  }

  return formatMeetupResponse(updated, userId);
}

export async function cancelMeetup(
  userId: string,
  meetupId: string,
  reason?: string
) {
  const now = new Date();

  const updated = await prisma.$transaction(async (tx) => {
    const meetup = await tx.meetup.findUnique({
      where: { id: meetupId },
      include: meetupInclude,
    });

    if (!meetup) {
      throw new AppError("Meetup not found", 404);
    }

    const isParticipant = meetup.participants.some((p) => p.userId === userId);
    if (!isParticipant) {
      throw new AppError("You are not a participant in this meetup", 403);
    }

    if (
      meetup.status !== "PENDING" &&
      meetup.status !== "CONFIRMED" &&
      meetup.status !== "RESCHEDULE_REQUESTED"
    ) {
      throw new AppError(
        `Cannot cancel a meetup with status ${meetup.status}`,
        409
      );
    }

    await tx.meetupRescheduleProposal.updateMany({
      where: { meetupId, status: "PENDING" },
      data: { status: "DECLINED", respondedAt: now },
    });

    await tx.meetup.update({
      where: { id: meetupId },
      data: {
        status: "CANCELLED",
        cancelledBy: userId,
        cancelledAt: now,
        cancelReason: reason?.trim() || null,
        activeProposalId: null,
      },
    });

    return tx.meetup.findUniqueOrThrow({
      where: { id: meetupId },
      include: meetupInclude,
    });
  });

  const callerPart = updated.participants.find((p) => p.userId === userId)!;
  const otherPart = updated.participants.find((p) => p.userId !== userId)!;
  const callerPetImg =
    callerPart.pet?.imageUrl || callerPart.pet?.images?.[0]?.imageUrl || null;

  await notifyMeetupUser(otherPart.userId, {
    meetupId: updated.id,
    type: "meetup_cancelled",
    title: "Meetup Cancelled",
    body: `${callerPart.pet.name}'s owner cancelled the scheduled meetup.`,
    senderAvatar: callerPetImg,
    collapseSuffix: "cancelled",
  });

  return formatMeetupResponse(updated, userId);
}

export async function reportAttendance(
  userId: string,
  meetupId: string,
  attendanceStatus: "ATTENDED" | "NO_SHOW"
) {
  const now = new Date();

  const updated = await prisma.$transaction(async (tx) => {
    const meetup = await tx.meetup.findUnique({
      where: { id: meetupId },
      include: meetupInclude,
    });

    if (!meetup) {
      throw new AppError("Meetup not found", 404);
    }

    const callerPart = meetup.participants.find((p) => p.userId === userId);
    const otherPart = meetup.participants.find((p) => p.userId !== userId);
    if (!callerPart || !otherPart) {
      throw new AppError("You are not a participant in this meetup", 403);
    }

    if (meetup.status !== "CONFIRMED") {
      throw new AppError(
        "Attendance can only be reported for confirmed meetups",
        409
      );
    }

    if (meetup.scheduledAt.getTime() > now.getTime()) {
      throw new AppError(
        "Attendance can only be reported after the scheduled meetup time",
        400
      );
    }

    if (callerPart.attendanceStatus !== "PENDING") {
      throw new AppError("You have already reported attendance", 409);
    }

    await tx.meetupParticipant.update({
      where: { id: callerPart.id },
      data: {
        attendanceStatus,
        attendanceReportedAt: now,
      },
    });

    const resolvedStatus = resolveAttendanceOutcome(
      attendanceStatus,
      otherPart.attendanceStatus
    );
    if (resolvedStatus) {
      await tx.meetup.update({
        where: { id: meetupId },
        data: { status: resolvedStatus },
      });
    }

    return tx.meetup.findUniqueOrThrow({
      where: { id: meetupId },
      include: meetupInclude,
    });
  });

  return formatMeetupResponse(updated, userId);
}
