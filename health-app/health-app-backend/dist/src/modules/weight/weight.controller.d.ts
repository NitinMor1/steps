import { WeightService } from './weight.service';
export declare class WeightController {
    private readonly weightService;
    constructor(weightService: WeightService);
    log(user: {
        id: string;
    }, data: any): Promise<{
        id: string;
        createdAt: Date;
        userId: string;
        source: import(".prisma/client").$Enums.DataSourceType;
        loggedAt: Date;
        weightKg: number;
        bodyFat: number | null;
    }>;
    getHistory(user: {
        id: string;
    }): Promise<{
        id: string;
        createdAt: Date;
        userId: string;
        source: import(".prisma/client").$Enums.DataSourceType;
        loggedAt: Date;
        weightKg: number;
        bodyFat: number | null;
    }[] | {
        weightKg: number;
        loggedAt: string;
    }[]>;
}
