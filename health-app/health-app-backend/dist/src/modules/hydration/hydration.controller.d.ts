import { HydrationService } from './hydration.service';
export declare class HydrationController {
    private readonly hydrationService;
    constructor(hydrationService: HydrationService);
    addWater(user: {
        id: string;
    }, body: {
        amountMl: number;
        loggedAt?: string;
    }): Promise<{
        id: string;
        amountMl: number;
        totalTodayMl: number;
        goalMl: number;
    }>;
    getToday(user: {
        id: string;
    }): Promise<{
        logs: {
            id: string;
            createdAt: Date;
            userId: string;
            source: import(".prisma/client").$Enums.DataSourceType;
            amountMl: number;
            loggedAt: Date;
        }[];
        totalMl: number;
        goalMl: number;
        progress: number;
    }>;
    deleteLog(user: {
        id: string;
    }, id: string): Promise<{
        message: string;
    }>;
}
