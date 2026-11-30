import { PrismaService } from '../../database/prisma.service';
export declare class DashboardService {
    private prisma;
    constructor(prisma: PrismaService);
    getToday(userId: string, date?: string): Promise<{
        date: string;
        user: {
            name: string;
            level: number;
            currentXp: number;
            nextLevelXp: number;
            coins: number;
            streak: number;
        };
        metrics: {
            steps: number;
            stepGoal: number;
            progressPercent: number;
            caloriesBurned: number;
            distanceKm: number;
            activeMinutes: number;
        };
        morningSummary: {
            greeting: string;
            message: string;
        };
        dailyQuests: {
            id: string;
            title: string;
            progress: number;
            isDone: boolean;
            rewardXp: number;
        }[];
        friendsTicker: {
            name: string;
            steps: number;
            status: string;
        }[];
        teamBattleSnippet: {
            teamName: string;
            opponentName: string;
            teamSteps: number;
            opponentSteps: number;
            leadingBy: number;
            status: string;
        };
    }>;
    getWellnessScore(userId: string): Promise<{
        score: number;
        grade: string;
        title: string;
        consistency: string;
    }>;
}
