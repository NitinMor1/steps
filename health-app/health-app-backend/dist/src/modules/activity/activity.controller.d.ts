import { ActivityService } from './activity.service';
export declare class ActivityController {
    private readonly activityService;
    constructor(activityService: ActivityService);
    getToday(user: {
        id: string;
    }, date?: string): Promise<{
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
    getHistory(user: {
        id: string;
    }, from?: string, to?: string): Promise<{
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
    sync(user: {
        id: string;
    }, data: any): Promise<{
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
    getMealCheckins(user: {
        id: string;
    }, from?: string, to?: string): Promise<{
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
    upsertMealCheckin(user: {
        id: string;
    }, data: any): Promise<{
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
