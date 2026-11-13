import { PrismaService } from '../../database/prisma.service';
export declare class InsightsService {
    private prisma;
    constructor(prisma: PrismaService);
    getWeekly(userId: string): Promise<{
        period: {
            from: string;
            to: string;
        };
        avgSteps: number;
        totalCalories: number;
        avgSleepMinutes: number;
        totalWaterMl: number;
        activeDays: number;
    }>;
}
