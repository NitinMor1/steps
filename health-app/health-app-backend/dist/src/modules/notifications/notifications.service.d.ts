import { PrismaService } from '../../database/prisma.service';
export declare class NotificationsService {
    private prisma;
    constructor(prisma: PrismaService);
    getSmartFeed(userId: string): Promise<{
        id: string;
        type: string;
        time: string;
        title: string;
        body: string;
        createdAt: string;
    }[]>;
    getPreferences(userId: string): Promise<{
        notificationsOn: boolean;
        morningBriefingEnabled: boolean;
        friendAlertsEnabled: boolean;
        battleRemindersEnabled: boolean;
        dailySummaryEnabled: boolean;
        morningBriefingTime: string;
        dailySummaryTime: string;
    }>;
    updatePreferences(userId: string, data: any): Promise<{
        id: string;
        createdAt: Date;
        updatedAt: Date;
        userId: string;
        theme: string;
        distanceUnit: string;
        notificationsOn: boolean;
        morningBriefingEnabled: boolean;
        friendAlertsEnabled: boolean;
        battleRemindersEnabled: boolean;
        dailySummaryEnabled: boolean;
        morningBriefingTime: string;
        dailySummaryTime: string;
    }>;
}
