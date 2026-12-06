import { PrismaService } from '../../database/prisma.service';
export declare class UsersService {
    private prisma;
    constructor(prisma: PrismaService);
    findById(id: string): Promise<{
        profile: {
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
        };
        preferences: {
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
        };
        id: string;
        createdAt: Date;
        email: string | null;
        phone: string | null;
        isVerified: boolean;
        isActive: boolean;
        updatedAt: Date;
    }>;
    deleteAccount(userId: string): Promise<{
        message: string;
    }>;
}
