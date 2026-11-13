import { PrismaService } from '../../database/prisma.service';
export declare class HydrationService {
    private prisma;
    constructor(prisma: PrismaService);
    addWater(userId: string, amountMl: number, loggedAt?: string): Promise<{
        id: string;
        amountMl: number;
        totalTodayMl: number;
        goalMl: number;
    }>;
    getToday(userId: string): Promise<{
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
    deleteLog(userId: string, id: string): Promise<{
        message: string;
    }>;
}
