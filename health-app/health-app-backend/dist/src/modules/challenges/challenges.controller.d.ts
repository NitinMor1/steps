import { ChallengesService } from './challenges.service';
export declare class ChallengesController {
    private readonly challengesService;
    constructor(challengesService: ChallengesService);
    getActiveChallenges(user: {
        id: string;
    }): Promise<{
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
    joinChallenge(user: {
        id: string;
    }, id: string): Promise<{
        success: boolean;
        challengeId: string;
        message: string;
    }>;
}
