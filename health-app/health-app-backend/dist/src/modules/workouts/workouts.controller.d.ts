import { WorkoutsService } from './workouts.service';
export declare class WorkoutsController {
    private readonly workoutsService;
    constructor(workoutsService: WorkoutsService);
    create(user: {
        id: string;
    }, data: any): Promise<{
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
    findAll(user: {
        id: string;
    }): Promise<{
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
    findOne(user: {
        id: string;
    }, id: string): Promise<{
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
