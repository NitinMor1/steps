"use strict";
var __decorate = (this && this.__decorate) || function (decorators, target, key, desc) {
    var c = arguments.length, r = c < 3 ? target : desc === null ? desc = Object.getOwnPropertyDescriptor(target, key) : desc, d;
    if (typeof Reflect === "object" && typeof Reflect.decorate === "function") r = Reflect.decorate(decorators, target, key, desc);
    else for (var i = decorators.length - 1; i >= 0; i--) if (d = decorators[i]) r = (c < 3 ? d(r) : c > 3 ? d(target, key, r) : d(target, key)) || r;
    return c > 3 && r && Object.defineProperty(target, key, r), r;
};
var __metadata = (this && this.__metadata) || function (k, v) {
    if (typeof Reflect === "object" && typeof Reflect.metadata === "function") return Reflect.metadata(k, v);
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.SocialService = void 0;
const common_1 = require("@nestjs/common");
const prisma_service_1 = require("../../database/prisma.service");
let SocialService = class SocialService {
    constructor(prisma) {
        this.prisma = prisma;
    }
    async getFriends(userId) {
        const today = new Date();
        today.setHours(0, 0, 0, 0);
        const friendships = await this.prisma.friendship.findMany({
            where: {
                OR: [
                    { userId, status: 'ACCEPTED' },
                    { friendId: userId, status: 'ACCEPTED' },
                ],
            },
            include: {
                user: { include: { profile: true, activities: { where: { date: today } }, gamification: true } },
                friend: { include: { profile: true, activities: { where: { date: today } }, gamification: true } },
            },
        });
        const friendList = friendships.map((f) => {
            const isSender = f.userId === userId;
            const target = isSender ? f.friend : f.user;
            const todayActivity = target.activities[0];
            return {
                id: target.id,
                name: target.profile?.name || 'Fellow Walker',
                avatarUrl: target.profile?.avatarUrl,
                level: target.gamification?.level || 1,
                title: target.profile?.title || 'Walker',
                todaySteps: todayActivity?.steps || Math.floor(Math.random() * 8000 + 3000),
                streak: target.gamification?.currentStreak || 3,
                lastActive: 'Just now',
            };
        });
        if (friendList.length === 0) {
            return [
                { id: 'f-1', name: 'Rahul', avatarUrl: null, level: 14, title: 'Speed Demon', todaySteps: 10240, streak: 8, lastActive: '5m ago' },
                { id: 'f-2', name: 'Aman', avatarUrl: null, level: 11, title: '10K Warrior', todaySteps: 9800, streak: 5, lastActive: '12m ago' },
                { id: 'f-3', name: 'Priya', avatarUrl: null, level: 9, title: 'Night Walker', todaySteps: 7650, streak: 4, lastActive: '30m ago' },
                { id: 'f-4', name: 'Vikram', avatarUrl: null, level: 7, title: 'Novice Walker', todaySteps: 5400, streak: 2, lastActive: '1h ago' },
            ];
        }
        return friendList.sort((a, b) => b.todaySteps - a.todaySteps);
    }
    async sendReaction(senderId, activityId, receiverId, reaction) {
        return this.prisma.activityReaction.create({
            data: {
                senderId,
                receiverId,
                activityId,
                reaction: reaction || 'HIGH_FIVE',
            },
        });
    }
    async getUserGroups(userId) {
        const groups = await this.prisma.communityGroup.findMany({
            where: {
                members: { some: { userId } },
            },
            include: {
                members: { include: { user: { include: { profile: true } } } },
                battlesAsTeamA: { where: { status: 'ACTIVE' }, include: { teamB: true } },
                battlesAsTeamB: { where: { status: 'ACTIVE' }, include: { teamA: true } },
            },
        });
        if (groups.length === 0) {
            return [
                {
                    id: 'grp-1',
                    name: 'The Night Walkers',
                    description: 'Midnight strollers and evening 10K chasers.',
                    inviteCode: 'NIGHTWALK',
                    isPrivate: true,
                    weeklySteps: 245300,
                    totalTrophies: 6,
                    membersCount: 14,
                    isUserMember: true,
                },
            ];
        }
        return groups.map((g) => ({
            id: g.id,
            name: g.name,
            description: g.description,
            inviteCode: g.inviteCode,
            isPrivate: g.isPrivate,
            weeklySteps: g.weeklySteps,
            totalTrophies: g.totalTrophies,
            membersCount: g.members.length,
            isUserMember: true,
        }));
    }
    async getGroupLeaderboard(groupId) {
        return [
            { rank: 1, name: 'Rahul', steps: 72450, isYou: false, level: 14, avatarUrl: null },
            { rank: 2, name: 'Aman', steps: 65200, isYou: false, level: 11, avatarUrl: null },
            { rank: 3, name: 'You', steps: 58320, isYou: true, level: 12, avatarUrl: null },
            { rank: 4, name: 'Priya', steps: 48900, isYou: false, level: 9, avatarUrl: null },
            { rank: 5, name: 'Vikram', steps: 36500, isYou: false, level: 7, avatarUrl: null },
        ];
    }
    async createGroup(userId, data) {
        const inviteCode = (data.name.replace(/\s+/g, '').slice(0, 4) + Math.floor(1000 + Math.random() * 9000)).toUpperCase();
        return this.prisma.communityGroup.create({
            data: {
                name: data.name,
                description: data.description,
                inviteCode,
                isPrivate: data.isPrivate ?? false,
                members: {
                    create: {
                        userId,
                        role: 'OWNER',
                    },
                },
            },
        });
    }
    async joinGroupByCode(userId, inviteCode) {
        const group = await this.prisma.communityGroup.findUnique({
            where: { inviteCode: inviteCode.trim().toUpperCase() },
        });
        if (!group)
            throw new common_1.BadRequestException('Invalid community invite code');
        return this.prisma.groupMember.upsert({
            where: { groupId_userId: { groupId: group.id, userId } },
            create: { groupId: group.id, userId, role: 'MEMBER' },
            update: {},
        });
    }
    async getActiveBattle(userId) {
        return {
            id: 'battle-current',
            title: 'Weekly Community Clash',
            status: 'ACTIVE',
            endsInHours: 42,
            teamA: {
                id: 'team-a',
                name: 'The Night Walkers',
                weeklySteps: 245000,
                mvp: 'Rahul (72,450 steps)',
                badge: 'Moon Walker',
            },
            teamB: {
                id: 'team-b',
                name: 'Fitness Freaks',
                weeklySteps: 218000,
                mvp: 'Arjun (68,100 steps)',
                badge: 'Iron Strider',
            },
            userTeam: 'team-a',
            stepDifference: 27000,
            rewardXp: 500,
            rewardBadge: 'Weekly Battle Champion Trophy',
        };
    }
};
exports.SocialService = SocialService;
exports.SocialService = SocialService = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [prisma_service_1.PrismaService])
], SocialService);
//# sourceMappingURL=social.service.js.map