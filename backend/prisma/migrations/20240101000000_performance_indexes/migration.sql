-- Performance indexes for PetMate
-- Run this migration to add indexes that improve query performance

-- ============================================================================
-- PETS TABLE INDEXES
-- ============================================================================

-- Composite index for matching deck feed queries
-- Filters by: userId (not), isActive, blocks, area, species, breed, age, photos
CREATE INDEX IF NOT EXISTS idx_pets_matching_deck 
ON "Pet" ("userId", "isActive", "animalType", "breed", "dateOfBirth", "name", "imageUrl", "profilePictureUrl")
WHERE "isActive" = true;

-- Index for pet activation queries
CREATE INDEX IF NOT EXISTS idx_pets_user_active 
ON "Pet" ("userId", "isActive") 
WHERE "isActive" = true;

-- Index for public pet profile lookups
CREATE INDEX IF NOT EXISTS idx_pets_public_profile 
ON "Pet" ("id", "userId", "isActive", "name", "imageUrl", "profilePictureUrl", "animalType", "breed", "gender", "dateOfBirth")
WHERE "isActive" = true;

-- ============================================================================
-- USERS TABLE INDEXES
-- ============================================================================

-- Index for user blocks (used in matching to exclude blocked users)
CREATE INDEX IF NOT EXISTS idx_user_blocks_lookup 
ON "UserBlock" ("blockerId", "blockedId");

-- Index for user profile lookups
CREATE INDEX IF NOT EXISTS idx_user_profile_lookup 
ON "Profile" ("userId") 
INCLUDE ("fullName", "profilePictureUrl", "imageUrl", "area", "location");

-- ============================================================================
-- MATCHING TABLE INDEXES
-- ============================================================================

-- Composite index for match lookups
CREATE INDEX IF NOT EXISTS idx_match_lookup 
ON "Match" ("petAId", "petBId", "status") 
WHERE "status" = 'ACTIVE';

-- Index for connection requests
CREATE INDEX IF NOT EXISTS idx_connection_request_pending 
ON "ConnectionRequest" ("senderPetId", "receiverPetId", "status", "expiresAt") 
WHERE "status" = 'PENDING';

-- Index for incoming/outgoing requests
CREATE INDEX IF NOT EXISTS idx_connection_request_user_status 
ON "ConnectionRequest" ("senderUserId", "receiverUserId", "status");

-- Index for pet swipes (cooldown queries)
CREATE INDEX IF NOT EXISTS idx_pet_swipe_cooldown 
ON "PetSwipe" ("swiperPetId", "action", "createdAt");

-- ============================================================================
-- SHOP TABLE INDEXES
-- ============================================================================

-- Composite index for product listings
CREATE INDEX IF NOT EXISTS idx_product_listing 
ON "Product" ("status", "categoryId", "brand", "basePrice", "discountedPrice", "createdAt")
WHERE "status" = 'ACTIVE';

-- Index for store products
CREATE INDEX IF NOT EXISTS idx_product_store 
ON "Product" ("storeId", "status", "createdAt");

-- Index for featured products
CREATE INDEX IF NOT EXISTS idx_product_featured 
ON "Product" ("isFeatured", "status", "createdAt")
WHERE "status" = 'ACTIVE' AND "isFeatured" = true;

-- Index for new arrivals
CREATE INDEX IF NOT EXISTS idx_product_new_arrivals 
ON "Product" ("status", "createdAt")
WHERE "status" = 'ACTIVE';

-- Index for search (full-text search support)
-- Note: For production, consider using PostgreSQL's full-text search (tsvector)
CREATE INDEX IF NOT EXISTS idx_product_search 
ON "Product" USING GIN (
  to_tsvector('english', "name" || ' ' || COALESCE("brand", '') || ' ' || COALESCE("description", ''))
);

-- ============================================================================
-- CHAT TABLE INDEXES
-- ============================================================================

-- Index for conversation lookups
CREATE INDEX IF NOT EXISTS idx_conversation_lookup 
ON "Match" ("id", "status") 
WHERE "status" = 'ACTIVE';

-- ============================================================================
-- EVENTS TABLE INDEXES
-- ============================================================================

-- Index for event listings
CREATE INDEX IF NOT EXISTS idx_event_listing 
ON "Event" ("status", "startDate", "city", "categoryId")
WHERE "status" = 'PUBLISHED';

-- ============================================================================
-- VETERINARIANS TABLE INDEXES
-- ============================================================================

-- Index for vet listings
CREATE INDEX IF NOT EXISTS idx_veterinarian_listing 
ON "Veterinarian" ("status", "city", "specialization")
WHERE "status" = 'ACTIVE';

-- Index for vet slots
CREATE INDEX IF NOT EXISTS idx_vet_slot_lookup 
ON "VetSlot" ("veterinarianId", "date", "isBooked")
WHERE "isBooked" = false;

-- ============================================================================
-- APPOINTMENTS TABLE INDEXES
-- ============================================================================

-- Index for user appointments
CREATE INDEX IF NOT EXISTS idx_appointment_user 
ON "Appointment" ("userId", "status", "scheduledAt");

-- Index for vet appointments
CREATE INDEX IF NOT EXISTS idx_appointment_vet 
ON "Appointment" ("veterinarianId", "status", "scheduledAt");

-- ============================================================================
-- NOTIFICATIONS TABLE INDEXES
-- ============================================================================

-- Index for user notifications
CREATE INDEX IF NOT EXISTS idx_notification_user 
ON "Notification" ("userId", "isRead", "createdAt");

-- ============================================================================
-- ANALYTICS / PARTITIONING SUGGESTIONS
-- ============================================================================

-- For high-volume tables, consider table partitioning:
-- ALTER TABLE "PetSwipe" PARTITION BY RANGE ("createdAt");
-- ALTER TABLE "ConnectionRequest" PARTITION BY RANGE ("createdAt");
-- ALTER TABLE "Notification" PARTITION BY RANGE ("createdAt");

-- For very large product tables, consider:
-- CREATE INDEX CONCURRENTLY for zero-downtime index creation