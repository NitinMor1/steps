import { PrismaService } from '../../database/prisma.service';
export declare class ProfilesService {
    private prisma;
    constructor(prisma: PrismaService);
    getProfile(userId: string): Promise<{
        id: string;
        name: string;
        createdAt: Date;
        updatedAt: Date;
        dob: Date | null;
        heightCm: number | null;
        gender: string | null;
        avatarUrl: string | null;
        userId: string;
    }>;
    updateProfile(userId: string, data: any): Promise<{
        id: string;
        name: string;
        createdAt: Date;
        updatedAt: Date;
        dob: Date | null;
        heightCm: number | null;
        gender: string | null;
        avatarUrl: string | null;
        userId: string;
    }>;
    getPreferences(userId: string): Promise<{
        id: string;
        createdAt: Date;
        updatedAt: Date;
        userId: string;
        theme: string;
        language: string;
        timezone: string;
        distanceUnit: string;
        weightUnit: string;
        waterUnit: string;
        notificationsOn: boolean;
        quietHoursStart: string | null;
        quietHoursEnd: string | null;
    }>;
    updatePreferences(userId: string, data: any): Promise<{
        id: string;
        createdAt: Date;
        updatedAt: Date;
        userId: string;
        theme: string;
        language: string;
        timezone: string;
        distanceUnit: string;
        weightUnit: string;
        waterUnit: string;
        notificationsOn: boolean;
        quietHoursStart: string | null;
        quietHoursEnd: string | null;
    }>;
}
