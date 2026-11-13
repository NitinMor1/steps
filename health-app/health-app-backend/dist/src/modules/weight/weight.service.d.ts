import { PrismaService } from '../../database/prisma.service';
export declare class WeightService {
    private prisma;
    constructor(prisma: PrismaService);
    log(userId: string, data: {
        weightKg: number;
        bodyFat?: number;
    }): Promise<{
        id: string;
        createdAt: Date;
        userId: string;
        source: import(".prisma/client").$Enums.DataSourceType;
        loggedAt: Date;
        weightKg: number;
        bodyFat: number | null;
    }>;
    getHistory(userId: string): Promise<{
        id: string;
        createdAt: Date;
        userId: string;
        source: import(".prisma/client").$Enums.DataSourceType;
        loggedAt: Date;
        weightKg: number;
        bodyFat: number | null;
    }[] | {
        weightKg: number;
        loggedAt: string;
    }[]>;
}
