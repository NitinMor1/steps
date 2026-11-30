import { ProfilesService } from './profiles.service';
export declare class ProfilesController {
    private readonly profilesService;
    constructor(profilesService: ProfilesService);
    getProfile(user: {
        id: string;
    }): Promise<{
        id: string;
        name: string;
        createdAt: Date;
        title: string;
        updatedAt: Date;
        dob: Date | null;
        heightCm: number | null;
        gender: string | null;
        avatarUrl: string | null;
        profileFrame: string;
        userId: string;
    }>;
    updateProfile(user: {
        id: string;
    }, data: any): Promise<{
        id: string;
        name: string;
        createdAt: Date;
        title: string;
        updatedAt: Date;
        dob: Date | null;
        heightCm: number | null;
        gender: string | null;
        avatarUrl: string | null;
        profileFrame: string;
        userId: string;
    }>;
    getPreferences(user: {
        id: string;
    }): Promise<{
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
    updatePreferences(user: {
        id: string;
    }, data: any): Promise<{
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
