import { LeaderboardPeriod, LeaderboardScope, SocialService } from './social.service';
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
        weeklySteps: number;
        dailyGoal: number;
        progress: number;
        streak: number;
        todayActivityId: string;
        lastActive: string;
    }[]>;
    getFriendRequests(user: {
        id: string;
    }): Promise<{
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
    searchUsers(user: {
        id: string;
    }, q?: string): Promise<{
        id: string;
        name: string;
        avatarUrl: string;
        level: number;
        title: string;
        todaySteps: number;
        friendshipStatus: "ACCEPTED" | "NONE" | "PENDING_SENT" | "PENDING_RECEIVED";
        requestId: string;
    }[]>;
    sendFriendRequest(user: {
        id: string;
    }, body: {
        friendId: string;
    }): Promise<{
        status: string;
        message: string;
        requestId?: undefined;
    } | {
        status: import(".prisma/client").$Enums.FriendshipStatus;
        requestId: string;
        message?: undefined;
    }>;
    respondFriendRequest(user: {
        id: string;
    }, body: {
        requestId: string;
        action: 'ACCEPT' | 'DECLINE';
    }): Promise<{
        status: string;
    }>;
    removeFriend(user: {
        id: string;
    }, friendId: string): Promise<{
        removed: boolean;
    }>;
    sendReaction(user: {
        id: string;
    }, body: {
        activityId?: string;
        receiverId: string;
        reaction: string;
    }): Promise<{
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
    getGroups(user: {
        id: string;
    }): Promise<{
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
    getGroupMembers(user: {
        id: string;
    }, id: string): Promise<{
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
    getGroupLeaderboard(user: {
        id: string;
    }, id: string): Promise<{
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
        weeklySteps: number;
        inviteCode: string;
        isPrivate: boolean;
        totalTrophies: number;
    }>;
    joinGroup(user: {
        id: string;
    }, body: {
        inviteCode: string;
    }): Promise<{
        joined: boolean;
        groupId: string;
        name: string;
    }>;
    addFriendToGroup(user: {
        id: string;
    }, id: string, body: {
        friendId: string;
    }): Promise<{
        added: boolean;
    }>;
    leaveGroup(user: {
        id: string;
    }, id: string): Promise<{
        left: boolean;
    }>;
    getLeaderboard(user: {
        id: string;
    }, scope?: LeaderboardScope, period?: LeaderboardPeriod, groupId?: string): Promise<{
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
    getActiveBattle(user: {
        id: string;
    }, groupId?: string): Promise<{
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
    startBattle(user: {
        id: string;
    }, body: {
        myGroupId: string;
        durationDays?: number;
    }): Promise<{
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
