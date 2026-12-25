import { PrismaService } from '../../database/prisma.service';
export declare class ActivityService {
    private prisma;
    constructor(prisma: PrismaService);
    private toDateOnly;
    getToday(userId: string, date?: string): Promise<{
        id: string;
        updatedAt: Date;
        userId: string;
        steps: number;
        date: Date;
        distanceMeters: number;
        activeCalories: number;
        activeMinutes: number;
        hourlySteps: import("@prisma/client/runtime/library").JsonValue | null;
    } | {
        date: Date;
        steps: number;
        distanceMeters: number;
        activeCalories: number;
        restingCalories: number;
        activeMinutes: number;
    }>;
    getHistory(userId: string, from?: string, to?: string): Promise<{
        id: string;
        updatedAt: Date;
        userId: string;
        steps: number;
        date: Date;
        distanceMeters: number;
        activeCalories: number;
        activeMinutes: number;
        hourlySteps: import("@prisma/client/runtime/library").JsonValue | null;
    }[]>;
    syncSummary(userId: string, data: any): Promise<{
        id: string;
        updatedAt: Date;
        userId: string;
        steps: number;
        date: Date;
        distanceMeters: number;
        activeCalories: number;
        activeMinutes: number;
        hourlySteps: import("@prisma/client/runtime/library").JsonValue | null;
    }>;
    getMealCheckins(userId: string, from?: string, to?: string): Promise<{
        id: string;
        createdAt: Date;
        updatedAt: Date;
        userId: string;
        date: Date;
        slot: string;
        optionId: string;
        optionTitle: string;
        approxCalories: number;
        isSkipped: boolean;
    }[]>;
    upsertMealCheckin(userId: string, data: any): Promise<{
        id: string;
        createdAt: Date;
        updatedAt: Date;
        userId: string;
        date: Date;
        slot: string;
        optionId: string;
        optionTitle: string;
        approxCalories: number;
        isSkipped: boolean;
    }>;
}
