import { PrismaService } from '../../database/prisma.service';
export declare class GamificationService {
    private prisma;
    constructor(prisma: PrismaService);
    private computeActivityMetrics;
    getUserStats(userId: string): Promise<{
        title: string;
        profileFrame: string;
        streakActive: boolean;
        id: string;
        updatedAt: Date;
        userId: string;
        level: number;
        currentXp: number;
        nextLevelXp: number;
        coins: number;
        currentStreak: number;
        bestStreak: number;
        avatarConfig: import("@prisma/client/runtime/library").JsonValue | null;
    }>;
    getDailyQuests(userId: string): Promise<{
        id: string;
        title: string;
        description: string;
        target: number;
        current: number;
        isCompleted: boolean;
        isClaimed: boolean;
        rewardXp: number;
        rewardCoins: number;
    }[]>;
    getBadges(userId: string): Promise<{
        id: string;
        name: string;
        description: string;
        unlocked: boolean;
        icon: string;
    }[]>;
    getVirtualJourney(userId: string): Promise<{
        journeyName: string;
        totalDistanceKm: number;
        completedDistanceKm: number;
        currentCheckpoint: string;
        nextCheckpoint: string;
        progressPercent: number;
        checkpoints: {
            name: string;
            distanceKm: number;
            reached: boolean;
        }[];
    }>;
    updateAvatar(userId: string, avatarConfig: any): Promise<{
        id: string;
        updatedAt: Date;
        userId: string;
        level: number;
        currentXp: number;
        nextLevelXp: number;
        coins: number;
        currentStreak: number;
        bestStreak: number;
        avatarConfig: import("@prisma/client/runtime/library").JsonValue | null;
    }>;
}
