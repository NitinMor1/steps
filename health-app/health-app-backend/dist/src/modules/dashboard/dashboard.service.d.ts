import { PrismaService } from '../../database/prisma.service';
export declare class DashboardService {
    private prisma;
    constructor(prisma: PrismaService);
    getToday(userId: string, date?: string): Promise<{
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
    getWellnessScore(userId: string): Promise<{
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
