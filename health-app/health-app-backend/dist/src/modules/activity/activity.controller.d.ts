import { ActivityService } from './activity.service';
export declare class ActivityController {
    private readonly activityService;
    constructor(activityService: ActivityService);
    getToday(user: {
        id: string;
    }): Promise<{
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
    getHistory(user: {
        id: string;
    }, from?: string, to?: string): Promise<{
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
    sync(user: {
        id: string;
    }, data: any): Promise<{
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
