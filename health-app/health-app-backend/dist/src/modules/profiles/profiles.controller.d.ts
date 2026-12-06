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
        currentWeightKg: number | null;
        targetWeightKg: number | null;
        activityLevel: string | null;
        waistCm: number | null;
        bodyFatPercent: number | null;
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
        currentWeightKg: number | null;
        targetWeightKg: number | null;
        activityLevel: string | null;
        waistCm: number | null;
        bodyFatPercent: number | null;
        gender: string | null;
        avatarUrl: string | null;
        profileFrame: string;
        userId: string;
    }>;
    getWeightRecords(user: {
        id: string;
    }): Promise<{
        id: string;
        createdAt: Date;
        bodyFatPercent: number | null;
        userId: string;
        weightKg: number;
        recordedAt: Date;
    }[]>;
    addWeightRecord(user: {
        id: string;
    }, data: any): Promise<{
        id: string;
        createdAt: Date;
        bodyFatPercent: number | null;
        userId: string;
        weightKg: number;
        recordedAt: Date;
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
