import { HealthService } from './health.service';
export declare class HealthController {
    private healthService;
    constructor(healthService: HealthService);
    sync(user: {
        id: string;
    }, body: any): Promise<{
        accepted: number;
        duplicates: number;
        syncStatus: string;
    }>;
}
