ALTER TABLE "UserProfile"
  ADD COLUMN "currentWeightKg" DOUBLE PRECISION,
  ADD COLUMN "targetWeightKg" DOUBLE PRECISION,
  ADD COLUMN "activityLevel" TEXT,
  ADD COLUMN "waistCm" DOUBLE PRECISION,
  ADD COLUMN "bodyFatPercent" DOUBLE PRECISION;

CREATE TABLE "WeightRecord" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "userId" UUID NOT NULL,
  "weightKg" DOUBLE PRECISION NOT NULL,
  "bodyFatPercent" DOUBLE PRECISION,
  "recordedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT "WeightRecord_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "WeightRecord_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX "WeightRecord_userId_recordedAt_idx" ON "WeightRecord"("userId", "recordedAt");
