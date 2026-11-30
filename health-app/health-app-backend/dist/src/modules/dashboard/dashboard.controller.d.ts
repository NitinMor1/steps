import { DashboardService } from './dashboard.service';
export declare class DashboardController {
    private readonly dashboardService;
    constructor(dashboardService: DashboardService);
    getToday(user: {
        id: string;
    }, date?: string): Promise<{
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
    getWellnessScore(user: {
        id: string;
    }): Promise<{
        score: number;
        grade: string;
        title: string;
        consistency: string;
    }>;
}
