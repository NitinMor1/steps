import { PrismaService } from '../../database/prisma.service';
export type LeaderboardScope = 'global' | 'group' | 'friends';
export type LeaderboardPeriod = 'today' | 'week' | 'all';
export declare class SocialService {
    private prisma;
    constructor(prisma: PrismaService);
    private toDateOnly;
    private daysAgoDate;
    private formatLastActive;
    private getUserStepTotals;
    private getAcceptedFriendIds;
    getFriends(userId: string): Promise<{
        id: string;
        name: string;
        avatarUrl: string;
        level: number;
        title: string;
        todaySteps: number;
        weeklySteps: number;
        dailyGoal: number;
        progress: number;
        streak: number;
        todayActivityId: string;
        lastActive: string;
    }[]>;
    getFriendRequests(userId: string): Promise<{
        incoming: {
            requestId: string;
            userId: string;
            name: string;
            avatarUrl: string;
            level: number;
            title: string;
            createdAt: Date;
        }[];
        outgoing: {
            requestId: string;
            userId: string;
            name: string;
            avatarUrl: string;
            level: number;
            title: string;
            createdAt: Date;
        }[];
    }>;
    searchUsers(userId: string, query: string): Promise<{
        id: string;
        name: string;
        avatarUrl: string;
        level: number;
        title: string;
        todaySteps: number;
        friendshipStatus: "ACCEPTED" | "NONE" | "PENDING_SENT" | "PENDING_RECEIVED";
        requestId: string;
    }[]>;
    sendFriendRequest(userId: string, friendId: string): Promise<{
        status: string;
        message: string;
        requestId?: undefined;
    } | {
        status: import(".prisma/client").$Enums.FriendshipStatus;
        requestId: string;
        message?: undefined;
    }>;
    respondFriendRequest(userId: string, requestId: string, action: 'ACCEPT' | 'DECLINE'): Promise<{
        status: string;
    }>;
    removeFriend(userId: string, friendId: string): Promise<{
        removed: boolean;
    }>;
    sendReaction(senderId: string, activityId: string | undefined, receiverId: string, reaction: string): Promise<{
        id: string;
        createdAt: Date;
        reaction: string;
        activityId: string;
        senderId: string;
        receiverId: string;
    } | {
        sent: boolean;
        reaction: string;
        note: string;
    }>;
    getUserGroups(userId: string): Promise<{
        id: string;
        name: string;
        description: string;
        inviteCode: string;
        isPrivate: boolean;
        todaySteps: number;
        weeklySteps: number;
        totalTrophies: number;
        membersCount: number;
        isUserMember: boolean;
        role: import(".prisma/client").$Enums.GroupRole;
        leaderName: string;
        leaderSteps: number;
    }[]>;
    getGroupMembers(userId: string, groupId: string): Promise<{
        userId: string;
        name: string;
        avatarUrl: string;
        level: number;
        title: string;
        role: import(".prisma/client").$Enums.GroupRole;
        todaySteps: number;
        weeklySteps: number;
        dailyGoal: number;
        progress: number;
        streak: number;
        isYou: boolean;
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
        weeklySteps: number;
        inviteCode: string;
        isPrivate: boolean;
        totalTrophies: number;
    }>;
    joinGroupByCode(userId: string, inviteCode: string): Promise<{
        joined: boolean;
        groupId: string;
        name: string;
    }>;
    addFriendToGroup(userId: string, groupId: string, friendId: string): Promise<{
        added: boolean;
    }>;
    leaveGroup(userId: string, groupId: string): Promise<{
        left: boolean;
    }>;
    getLeaderboard(userId: string, params: {
        scope?: LeaderboardScope;
        period?: LeaderboardPeriod;
        groupId?: string;
    }): Promise<{
        scope: LeaderboardScope;
        period: LeaderboardPeriod;
        groupName: string;
        totalParticipants: number;
        leaderGapText: string;
        myEntry: {
            userId: string;
            name: string;
            avatarUrl: string;
            level: number;
            title: string;
            streak: number;
            dailyGoal: number;
            steps: number;
            isYou: boolean;
            rank: number;
        };
        entries: {
            userId: string;
            name: string;
            avatarUrl: string;
            level: number;
            title: string;
            streak: number;
            dailyGoal: number;
            steps: number;
            isYou: boolean;
            rank: number;
        }[];
    }>;
    getGroupLeaderboard(userId: string, groupId: string): Promise<{
        userId: string;
        name: string;
        avatarUrl: string;
        level: number;
        title: string;
        streak: number;
        dailyGoal: number;
        steps: number;
        isYou: boolean;
        rank: number;
    }[]>;
    getActiveBattle(userId: string, groupId?: string): Promise<{
        raceTitle: string;
        raceStandings: {
            ratioOfLeader: number;
            userId: string;
            name: string;
            avatarUrl: string;
            level: number;
            todaySteps: number;
            weeklySteps: number;
            dailyGoal: number;
            progress: number;
            isYou: boolean;
            rank: number;
        }[];
        groupBattle: Record<string, unknown>;
        hasGroups: boolean;
    }>;
    startGroupBattle(userId: string, myGroupId: string, durationDays?: number): Promise<{
        id: string;
        createdAt: Date;
        status: import(".prisma/client").$Enums.BattleStatus;
        teamAId: string;
        teamBId: string;
        scoreA: number;
        scoreB: number;
        startsAt: Date;
        endsAt: Date;
        winningTeamId: string | null;
    }>;
}
