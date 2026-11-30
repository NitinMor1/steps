import { PrismaService } from '../../database/prisma.service';
export declare class SocialService {
    private prisma;
    constructor(prisma: PrismaService);
    getFriends(userId: string): Promise<{
        id: string;
        name: string;
        avatarUrl: string;
        level: number;
        title: string;
        todaySteps: number;
        streak: number;
        lastActive: string;
    }[]>;
    sendReaction(senderId: string, activityId: string, receiverId: string, reaction: string): Promise<{
        id: string;
        createdAt: Date;
        reaction: string;
        activityId: string;
        senderId: string;
        receiverId: string;
    }>;
    getUserGroups(userId: string): Promise<{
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
    getGroupLeaderboard(groupId: string): Promise<{
        rank: number;
        name: string;
        steps: number;
        isYou: boolean;
        level: number;
        avatarUrl: any;
    }[]>;
    createGroup(userId: string, data: {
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
    joinGroupByCode(userId: string, inviteCode: string): Promise<{
        id: string;
        userId: string;
        groupId: string;
        role: import(".prisma/client").$Enums.GroupRole;
        contributionSteps: number;
        joinedAt: Date;
    }>;
    getActiveBattle(userId: string): Promise<{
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
