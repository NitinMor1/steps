import { PrismaService } from '../../database/prisma.service';
export declare class ActivityService {
    private prisma;
    constructor(prisma: PrismaService);
    getToday(userId: string): Promise<{
        id: string;
        updatedAt: Date;
        userId: string;
        date: Date;
        steps: number;
        distanceMeters: number;
        activeCalories: number;
        activeMinutes: number;
        hourlySteps: import("@prisma/client/runtime/library").JsonValue | null;
    } | {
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
        date: Date;
        steps: number;
        distanceMeters: number;
        activeCalories: number;
        activeMinutes: number;
        hourlySteps: import("@prisma/client/runtime/library").JsonValue | null;
    }[] | {
        date: string;
        steps: number;
        distanceMeters: number;
        activeCalories: number;
        activeMinutes: number;
    }[]>;
    syncSummary(userId: string, data: any): Promise<{
        id: string;
        updatedAt: Date;
        userId: string;
        date: Date;
        steps: number;
        distanceMeters: number;
        activeCalories: number;
        activeMinutes: number;
        hourlySteps: import("@prisma/client/runtime/library").JsonValue | null;
    }>;
}
