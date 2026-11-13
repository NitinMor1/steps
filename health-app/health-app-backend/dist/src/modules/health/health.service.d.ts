import { PrismaService } from '../../database/prisma.service';
export declare class HealthService {
    private prisma;
    constructor(prisma: PrismaService);
    syncRecords(userId: string, platform: string, records: any[]): Promise<{
        accepted: number;
        duplicates: number;
        syncStatus: string;
    }>;
}
