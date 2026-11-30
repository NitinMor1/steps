import { GamificationService } from './gamification.service';
export declare class GamificationController {
    private readonly gamificationService;
    constructor(gamificationService: GamificationService);
    getUserStats(user: {
        id: string;
    }): Promise<{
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
    getDailyQuests(user: {
        id: string;
    }): Promise<{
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
    getBadges(user: {
        id: string;
    }): Promise<{
        id: string;
        name: string;
        description: string;
        unlocked: boolean;
        icon: string;
    }[]>;
    getVirtualJourney(user: {
        id: string;
    }): Promise<{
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
    updateAvatar(user: {
        id: string;
    }, body: any): Promise<{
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
