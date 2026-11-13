import { PrismaService } from '../../database/prisma.service';
export declare class SleepService {
    private prisma;
    constructor(prisma: PrismaService);
    getToday(userId: string): Promise<{
        id: string;
        createdAt: Date;
        userId: string;
        source: import(".prisma/client").$Enums.DataSourceType;
        startedAt: Date;
        endedAt: Date;
        durationSec: number;
        sourceRecordId: string | null;
        sleepStages: import("@prisma/client/runtime/library").JsonValue | null;
    } | {
        durationSec: number;
        startedAt: string;
        endedAt: string;
        source: "HEALTH_CONNECT";
    }>;
    sync(userId: string, sessions: any[]): Promise<{
        synced: number;
    }>;
}
