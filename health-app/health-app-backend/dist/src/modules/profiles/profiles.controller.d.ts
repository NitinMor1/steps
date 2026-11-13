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
        updatedAt: Date;
        dob: Date | null;
        heightCm: number | null;
        gender: string | null;
        avatarUrl: string | null;
        userId: string;
    }>;
    updateProfile(user: {
        id: string;
    }, data: any): Promise<{
        id: string;
        name: string;
        createdAt: Date;
        updatedAt: Date;
        dob: Date | null;
        heightCm: number | null;
        gender: string | null;
        avatarUrl: string | null;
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
        language: string;
        timezone: string;
        distanceUnit: string;
        weightUnit: string;
        waterUnit: string;
        notificationsOn: boolean;
        quietHoursStart: string | null;
        quietHoursEnd: string | null;
    }>;
    updatePreferences(user: {
        id: string;
    }, data: any): Promise<{
        id: string;
        createdAt: Date;
        updatedAt: Date;
        userId: string;
        theme: string;
        language: string;
        timezone: string;
        distanceUnit: string;
        weightUnit: string;
        waterUnit: string;
        notificationsOn: boolean;
        quietHoursStart: string | null;
        quietHoursEnd: string | null;
    }>;
}
