import { PrismaService } from '../../database/prisma.service';
export declare class ProfilesService {
    private prisma;
    private readonly logger;
    constructor(prisma: PrismaService);
    getProfile(userId: string): Promise<{
        id: string;
        name: string;
        createdAt: Date;
        title: string;
        updatedAt: Date;
        dob: Date | null;
        heightCm: number | null;
        currentWeightKg: number | null;
        targetWeightKg: number | null;
        activityLevel: string | null;
        waistCm: number | null;
        bodyFatPercent: number | null;
        gender: string | null;
        avatarUrl: string | null;
        profileFrame: string;
        userId: string;
    }>;
    updateProfile(userId: string, data: any): Promise<{
        id: string;
        name: string;
        createdAt: Date;
        title: string;
        updatedAt: Date;
        dob: Date | null;
        heightCm: number | null;
        currentWeightKg: number | null;
        targetWeightKg: number | null;
        activityLevel: string | null;
        waistCm: number | null;
        bodyFatPercent: number | null;
        gender: string | null;
        avatarUrl: string | null;
        profileFrame: string;
        userId: string;
    }>;
    getWeightRecords(userId: string): Promise<{
        id: string;
        createdAt: Date;
        bodyFatPercent: number | null;
        userId: string;
        weightKg: number;
        recordedAt: Date;
    }[]>;
    addWeightRecord(userId: string, data: any): Promise<{
        id: string;
        createdAt: Date;
        bodyFatPercent: number | null;
        userId: string;
        weightKg: number;
        recordedAt: Date;
    }>;
    getPreferences(userId: string): Promise<{
        id: string;
        createdAt: Date;
        updatedAt: Date;
        userId: string;
        theme: string;
        distanceUnit: string;
        notificationsOn: boolean;
        morningBriefingEnabled: boolean;
        friendAlertsEnabled: boolean;
        battleRemindersEnabled: boolean;
        dailySummaryEnabled: boolean;
        morningBriefingTime: string;
        dailySummaryTime: string;
    }>;
    updatePreferences(userId: string, data: any): Promise<{
        id: string;
        createdAt: Date;
        updatedAt: Date;
        userId: string;
        theme: string;
        distanceUnit: string;
        notificationsOn: boolean;
        morningBriefingEnabled: boolean;
        friendAlertsEnabled: boolean;
        battleRemindersEnabled: boolean;
        dailySummaryEnabled: boolean;
        morningBriefingTime: string;
        dailySummaryTime: string;
    }>;
}
