import { PrismaService } from '../../database/prisma.service';
export declare class UsersService {
    private prisma;
    constructor(prisma: PrismaService);
    findById(id: string): Promise<{
        profile: {
            id: string;
            name: string;
            createdAt: Date;
            updatedAt: Date;
            dob: Date | null;
            heightCm: number | null;
            gender: string | null;
            avatarUrl: string | null;
            userId: string;
        };
        preferences: {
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
