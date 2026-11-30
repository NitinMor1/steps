import { PrismaService } from '../../database/prisma.service';
export declare class GoalsService {
    private prisma;
    constructor(prisma: PrismaService);
    findAll(userId: string): Promise<{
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
    setStepGoal(userId: string, target: number): Promise<{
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
