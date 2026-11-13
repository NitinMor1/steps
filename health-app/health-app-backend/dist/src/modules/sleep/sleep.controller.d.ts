import { SleepService } from './sleep.service';
export declare class SleepController {
    private readonly sleepService;
    constructor(sleepService: SleepService);
    getToday(user: {
        id: string;
    }): Promise<{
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
    sync(user: {
        id: string;
    }, body: {
        sessions: any[];
    }): Promise<{
        synced: number;
    }>;
}
