import { GoalsService } from './goals.service';
export declare class GoalsController {
    private goalsService;
    constructor(goalsService: GoalsService);
    findAll(user: {
        id: string;
    }): Promise<{
        id: string;
        createdAt: Date;
        isActive: boolean;
        updatedAt: Date;
        userId: string;
        metric: string;
        target: number;
        unit: string;
        period: import(".prisma/client").$Enums.GoalPeriod;
    }[] | {
        id: string;
        metric: string;
        target: number;
        unit: string;
    }[]>;
    setStepGoal(user: {
        id: string;
    }, body: {
        target: number;
    }): Promise<{
        id: string;
        createdAt: Date;
        isActive: boolean;
        updatedAt: Date;
        userId: string;
        metric: string;
        target: number;
        unit: string;
        period: import(".prisma/client").$Enums.GoalPeriod;
    }>;
}
