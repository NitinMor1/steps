-- CreateTable
CREATE TABLE "MealCheckin" (
    "id" UUID NOT NULL,
    "userId" UUID NOT NULL,
    "date" DATE NOT NULL,
    "slot" TEXT NOT NULL,
    "optionId" TEXT NOT NULL,
    "optionTitle" TEXT NOT NULL,
    "approxCalories" INTEGER NOT NULL DEFAULT 0,
    "isSkipped" BOOLEAN NOT NULL DEFAULT false,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "MealCheckin_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "MealCheckin_userId_date_idx" ON "MealCheckin"("userId", "date");

-- CreateIndex
CREATE UNIQUE INDEX "MealCheckin_userId_date_slot_key" ON "MealCheckin"("userId", "date", "slot");

-- AddForeignKey
ALTER TABLE "MealCheckin" ADD CONSTRAINT "MealCheckin_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;
