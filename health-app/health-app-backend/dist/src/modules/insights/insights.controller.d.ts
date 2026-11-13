import { InsightsService } from './insights.service';
export declare class InsightsController {
    private readonly insightsService;
    constructor(insightsService: InsightsService);
    getWeekly(user: {
        id: string;
    }): Promise<{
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
