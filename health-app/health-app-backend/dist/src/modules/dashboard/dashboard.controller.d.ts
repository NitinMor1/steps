import { DashboardService } from './dashboard.service';
export declare class DashboardController {
    private readonly dashboardService;
    constructor(dashboardService: DashboardService);
    getToday(user: {
        id: string;
    }, date?: string): Promise<{
        date: string;
        steps: {
            value: number;
            goal: number;
            progress: number;
        };
        distance: {
            value: number;
            unit: string;
        };
        calories: {
            active: number;
            resting: number;
            unit: string;
        };
        water: {
            consumed: number;
            goal: number;
            unit: string;
            progress: number;
        };
        sleep: {
            durationMinutes: number;
            startedAt: Date;
            endedAt: Date;
        };
        weight: {
            value: number;
            unit: string;
        };
        wellnessScore: number;
        dataStatus: {
            activity: string;
            sleep: string;
        };
    }>;
    getWellnessScore(user: {
        id: string;
    }): Promise<{
        id: string;
        createdAt: Date;
        userId: string;
        summary: string | null;
        date: Date;
        score: number | null;
        breakdown: import("@prisma/client/runtime/library").JsonValue | null;
    } | {
        score: number;
        breakdown: {
            activity: number;
            hydration: number;
            sleep: number;
            habits: number;
        };
        summary: string;
    }>;
}
