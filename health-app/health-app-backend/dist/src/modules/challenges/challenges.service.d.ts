import { PrismaService } from '../../database/prisma.service';
export declare class ChallengesService {
    private prisma;
    constructor(prisma: PrismaService);
    getActiveChallenges(userId: string): Promise<{
        id: string;
        title: string;
        description: string;
        type: string;
        target: number;
        currentProgress: number;
        isCompleted: boolean;
        rewardXp: number;
        rewardCoins: number;
        category: string;
        participantsCount: number;
    }[]>;
    joinChallenge(userId: string, challengeId: string): Promise<{
        success: boolean;
        challengeId: string;
        message: string;
    }>;
}
