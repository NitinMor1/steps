import { PrismaService } from '../../database/prisma.service';
export declare class WorkoutsService {
    private prisma;
    constructor(prisma: PrismaService);
    create(userId: string, data: any): Promise<{
        id: string;
        calories: number | null;
        createdAt: Date;
        type: import(".prisma/client").$Enums.WorkoutType;
        userId: string;
        distanceMeters: number | null;
        status: import(".prisma/client").$Enums.WorkoutStatus;
        source: import(".prisma/client").$Enums.DataSourceType;
        startedAt: Date;
        endedAt: Date;
        durationSec: number;
        averagePace: number | null;
        averageHeartRate: number | null;
        routeData: import("@prisma/client/runtime/library").JsonValue | null;
        notes: string | null;
    }>;
    findAll(userId: string): Promise<{
        id: string;
        calories: number | null;
        createdAt: Date;
        type: import(".prisma/client").$Enums.WorkoutType;
        userId: string;
        distanceMeters: number | null;
        status: import(".prisma/client").$Enums.WorkoutStatus;
        source: import(".prisma/client").$Enums.DataSourceType;
        startedAt: Date;
        endedAt: Date;
        durationSec: number;
        averagePace: number | null;
        averageHeartRate: number | null;
        routeData: import("@prisma/client/runtime/library").JsonValue | null;
        notes: string | null;
    }[]>;
    findOne(userId: string, id: string): Promise<{
        id: string;
        calories: number | null;
        createdAt: Date;
        type: import(".prisma/client").$Enums.WorkoutType;
        userId: string;
        distanceMeters: number | null;
        status: import(".prisma/client").$Enums.WorkoutStatus;
        source: import(".prisma/client").$Enums.DataSourceType;
        startedAt: Date;
        endedAt: Date;
        durationSec: number;
        averagePace: number | null;
        averageHeartRate: number | null;
        routeData: import("@prisma/client/runtime/library").JsonValue | null;
        notes: string | null;
    }>;
}
