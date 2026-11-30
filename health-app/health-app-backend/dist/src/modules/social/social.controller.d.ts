import { SocialService } from './social.service';
export declare class SocialController {
    private readonly socialService;
    constructor(socialService: SocialService);
    getFriends(user: {
        id: string;
    }): Promise<{
        id: string;
        name: string;
        avatarUrl: string;
        level: number;
        title: string;
        todaySteps: number;
        streak: number;
        lastActive: string;
    }[]>;
    sendReaction(user: {
        id: string;
    }, body: {
        activityId: string;
        receiverId: string;
        reaction: string;
    }): Promise<{
        id: string;
        createdAt: Date;
        reaction: string;
        activityId: string;
        senderId: string;
        receiverId: string;
    }>;
    getGroups(user: {
        id: string;
    }): Promise<{
        id: string;
        name: string;
        description: string;
        inviteCode: string;
        isPrivate: boolean;
        weeklySteps: number;
        totalTrophies: number;
        membersCount: number;
        isUserMember: boolean;
    }[]>;
    getGroupLeaderboard(id: string): Promise<{
        rank: number;
        name: string;
        steps: number;
        isYou: boolean;
        level: number;
        avatarUrl: any;
    }[]>;
    createGroup(user: {
        id: string;
    }, body: {
        name: string;
        description?: string;
        isPrivate?: boolean;
    }): Promise<{
        id: string;
        name: string;
        description: string | null;
        createdAt: Date;
        updatedAt: Date;
        avatarUrl: string | null;
        inviteCode: string;
        isPrivate: boolean;
        weeklySteps: number;
        totalTrophies: number;
    }>;
    joinGroup(user: {
        id: string;
    }, body: {
        inviteCode: string;
    }): Promise<{
        id: string;
        userId: string;
        groupId: string;
        role: import(".prisma/client").$Enums.GroupRole;
        contributionSteps: number;
        joinedAt: Date;
    }>;
    getActiveBattle(user: {
        id: string;
    }): Promise<{
        id: string;
        title: string;
        status: string;
        endsInHours: number;
        teamA: {
            id: string;
            name: string;
            weeklySteps: number;
            mvp: string;
            badge: string;
        };
        teamB: {
            id: string;
            name: string;
            weeklySteps: number;
            mvp: string;
            badge: string;
        };
        userTeam: string;
        stepDifference: number;
        rewardXp: number;
        rewardBadge: string;
    }>;
}
