import { NotificationsService } from './notifications.service';
export declare class NotificationsController {
    private readonly notificationsService;
    constructor(notificationsService: NotificationsService);
    getSmartFeed(user: {
        id: string;
    }): Promise<{
        id: string;
        type: string;
        time: string;
        title: string;
        body: string;
        createdAt: string;
    }[]>;
    getPreferences(user: {
        id: string;
    }): Promise<{
        notificationsOn: boolean;
        morningBriefingEnabled: boolean;
        friendAlertsEnabled: boolean;
        battleRemindersEnabled: boolean;
        dailySummaryEnabled: boolean;
        morningBriefingTime: string;
        dailySummaryTime: string;
    }>;
    updatePreferences(user: {
        id: string;
    }, body: any): Promise<{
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
