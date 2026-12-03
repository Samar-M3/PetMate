-- CreateEnum
CREATE TYPE "MeetupType" AS ENUM ('SOCIAL', 'COMPATIBILITY', 'BREEDING');

-- CreateEnum
CREATE TYPE "MeetupStatus" AS ENUM ('PENDING', 'CONFIRMED', 'RESCHEDULE_REQUESTED', 'DECLINED', 'CANCELLED', 'COMPLETED', 'NO_SHOW');

-- CreateEnum
CREATE TYPE "MeetupResponseStatus" AS ENUM ('PENDING', 'ACCEPTED', 'DECLINED', 'RESCHEDULE_REQUESTED');

-- CreateEnum
CREATE TYPE "MeetupAttendanceStatus" AS ENUM ('PENDING', 'ATTENDED', 'NO_SHOW');

-- CreateTable
CREATE TABLE "meetups" (
    "id" TEXT NOT NULL,
    "match_id" TEXT NOT NULL,
    "proposer_id" TEXT NOT NULL,
    "type" "MeetupType" NOT NULL,
    "status" "MeetupStatus" NOT NULL DEFAULT 'PENDING',
    "scheduled_at" TIMESTAMP(3) NOT NULL,
    "location" TEXT NOT NULL,
    "location_details" TEXT,
    "notes" TEXT,
    "active_proposal_id" TEXT,
    "cancelled_by" TEXT,
    "cancelled_at" TIMESTAMP(3),
    "cancel_reason" TEXT,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "meetups_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "meetup_participants" (
    "id" TEXT NOT NULL,
    "meetup_id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "pet_id" TEXT NOT NULL,
    "role" TEXT NOT NULL,
    "response_status" "MeetupResponseStatus" NOT NULL DEFAULT 'PENDING',
    "responded_at" TIMESTAMP(3),
    "attendance_status" "MeetupAttendanceStatus" NOT NULL DEFAULT 'PENDING',
    "attendance_reported_at" TIMESTAMP(3),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "meetup_participants_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "meetup_reschedule_proposals" (
    "id" TEXT NOT NULL,
    "meetup_id" TEXT NOT NULL,
    "proposed_by_id" TEXT NOT NULL,
    "proposed_scheduled_at" TIMESTAMP(3) NOT NULL,
    "proposed_location" TEXT NOT NULL,
    "proposed_location_details" TEXT,
    "reason" TEXT,
    "status" "MeetupResponseStatus" NOT NULL DEFAULT 'PENDING',
    "responded_by_id" TEXT,
    "responded_at" TIMESTAMP(3),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "meetup_reschedule_proposals_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "meetups_match_id_status_idx" ON "meetups"("match_id", "status");

-- CreateIndex
CREATE INDEX "meetups_status_scheduled_at_idx" ON "meetups"("status", "scheduled_at");

-- CreateIndex
CREATE INDEX "meetups_proposer_id_idx" ON "meetups"("proposer_id");

-- CreateIndex
CREATE INDEX "meetup_participants_user_id_response_status_idx" ON "meetup_participants"("user_id", "response_status");

-- CreateIndex
CREATE INDEX "meetup_participants_pet_id_idx" ON "meetup_participants"("pet_id");

-- CreateIndex
CREATE UNIQUE INDEX "meetup_participants_meetup_id_user_id_key" ON "meetup_participants"("meetup_id", "user_id");

-- CreateIndex
CREATE INDEX "meetup_reschedule_proposals_meetup_id_status_idx" ON "meetup_reschedule_proposals"("meetup_id", "status");

-- CreateIndex
CREATE INDEX "meetup_reschedule_proposals_proposed_by_id_idx" ON "meetup_reschedule_proposals"("proposed_by_id");

-- AddForeignKey
ALTER TABLE "meetups" ADD CONSTRAINT "meetups_match_id_fkey" FOREIGN KEY ("match_id") REFERENCES "matches"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "meetups" ADD CONSTRAINT "meetups_proposer_id_fkey" FOREIGN KEY ("proposer_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "meetup_participants" ADD CONSTRAINT "meetup_participants_meetup_id_fkey" FOREIGN KEY ("meetup_id") REFERENCES "meetups"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "meetup_participants" ADD CONSTRAINT "meetup_participants_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "meetup_participants" ADD CONSTRAINT "meetup_participants_pet_id_fkey" FOREIGN KEY ("pet_id") REFERENCES "pets"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "meetup_reschedule_proposals" ADD CONSTRAINT "meetup_reschedule_proposals_meetup_id_fkey" FOREIGN KEY ("meetup_id") REFERENCES "meetups"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "meetup_reschedule_proposals" ADD CONSTRAINT "meetup_reschedule_proposals_proposed_by_id_fkey" FOREIGN KEY ("proposed_by_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "meetup_reschedule_proposals" ADD CONSTRAINT "meetup_reschedule_proposals_responded_by_id_fkey" FOREIGN KEY ("responded_by_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;
