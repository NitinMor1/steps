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
exports.GamificationService = void 0;
const common_1 = require("@nestjs/common");
const prisma_service_1 = require("../../database/prisma.service");
let GamificationService = class GamificationService {
    constructor(prisma) {
        this.prisma = prisma;
    }
    async computeActivityMetrics(userId) {
        const [activities, stepGoal, profile] = await Promise.all([
            this.prisma.activitySummary.findMany({
                where: { userId },
                orderBy: { date: 'asc' },
            }),
            this.prisma.healthGoal.findFirst({
                where: { userId, metric: 'STEPS', isActive: true },
            }),
            this.prisma.userProfile.findUnique({ where: { userId } }),
        ]);
        const dailyTarget = stepGoal?.target ?? 10000;
        let totalSteps = 0;
        let totalDistanceMeters = 0;
        let maxDailySteps = 0;
        let activeDays = 0;
        let goalMetDays = 0;
        let bestStreak = 0;
        let runningStreak = 0;
        let prevDateMs = null;
        for (const day of activities) {
            totalSteps += day.steps;
            totalDistanceMeters += day.distanceMeters;
            if (day.steps > maxDailySteps)
                maxDailySteps = day.steps;
            if (day.steps > 0)
                activeDays++;
            const dayMs = new Date(day.date).setUTCHours(0, 0, 0, 0);
            if (day.steps >= dailyTarget) {
                goalMetDays++;
                if (prevDateMs !== null && dayMs - prevDateMs === 86400000) {
                    runningStreak++;
                }
                else {
                    runningStreak = 1;
                }
                if (runningStreak > bestStreak)
                    bestStreak = runningStreak;
                prevDateMs = dayMs;
            }
            else {
                runningStreak = 0;
                prevDateMs = dayMs;
            }
        }
        let currentStreak = 0;
        if (runningStreak > 0 && prevDateMs !== null) {
            const todayMs = new Date().setUTCHours(0, 0, 0, 0);
            if (todayMs - prevDateMs <= 86400000) {
                currentStreak = runningStreak;
            }
        }
        const totalXp = Math.floor(totalSteps / 25) + goalMetDays * 100;
        const xpPerLevel = 500;
        const level = Math.floor(totalXp / xpPerLevel) + 1;
        const currentXp = totalXp % xpPerLevel;
        const nextLevelXp = xpPerLevel;
        const coins = Math.floor(totalXp / 10);
        const title = level >= 20
            ? 'Apex Legend'
            : level >= 12
                ? 'Trailblazer'
                : level >= 6
                    ? 'Stride Seeker'
                    : level >= 2
                        ? 'Active Walker'
                        : 'Novice Walker';
        const profileFrame = level >= 15
            ? 'frame_platinum'
            : level >= 8
                ? 'frame_gold'
                : level >= 3
                    ? 'frame_silver'
                    : 'frame_bronze';
        return {
            totalSteps,
            totalDistanceMeters,
            maxDailySteps,
            activeDays,
            goalMetDays,
            currentStreak,
            bestStreak,
            level,
            currentXp,
            nextLevelXp,
            coins,
            title,
            profileFrame,
            profile,
        };
    }
    async getUserStats(userId) {
        const metrics = await this.computeActivityMetrics(userId);
        const gamification = await this.prisma.userGamification.upsert({
            where: { userId },
            update: {
                level: metrics.level,
                currentXp: metrics.currentXp,
                nextLevelXp: metrics.nextLevelXp,
                coins: metrics.coins,
                currentStreak: metrics.currentStreak,
                bestStreak: metrics.bestStreak,
            },
            create: {
                userId,
                level: metrics.level,
                currentXp: metrics.currentXp,
                nextLevelXp: metrics.nextLevelXp,
                coins: metrics.coins,
                currentStreak: metrics.currentStreak,
                bestStreak: metrics.bestStreak,
                avatarConfig: {
                    skin: 'classic',
                    outfit: 'cyber_runner',
                },
            },
        });
        return {
            ...gamification,
            title: metrics.title,
            profileFrame: metrics.profileFrame,
            streakActive: metrics.currentStreak > 0,
        };
    }
    async getDailyQuests(userId) {
        return [
            {
                id: 'q-1',
                title: 'Morning Momentum',
                description: 'Walk 2,000 steps before 12:00 PM',
                target: 2000,
                current: 2000,
                isCompleted: true,
                isClaimed: false,
                rewardXp: 50,
                rewardCoins: 15,
            },
            {
                id: 'q-2',
                title: 'Brisk Break',
                description: 'Log a 10-minute active continuous walk',
                target: 10,
                current: 8,
                isCompleted: false,
                isClaimed: false,
                rewardXp: 40,
                rewardCoins: 10,
            },
            {
                id: 'q-3',
                title: 'Beat Yesterday',
                description: 'Surpass yesterday’s step total (8,450)',
                target: 8451,
                current: 8450,
                isCompleted: false,
                isClaimed: false,
                rewardXp: 80,
                rewardCoins: 25,
            },
        ];
    }
    async getBadges(userId) {
        const m = await this.computeActivityMetrics(userId);
        const totalKm = m.totalDistanceMeters / 1000;
        return [
            {
                id: 'b-1',
                name: 'First Steps',
                description: 'Log your first 1,000 steps in a day',
                unlocked: m.maxDailySteps >= 1000,
                icon: 'directions_walk',
            },
            {
                id: 'b-2',
                name: 'First 5K',
                description: 'Crush 5,000 steps in a single day',
                unlocked: m.maxDailySteps >= 5000,
                icon: 'bolt',
            },
            {
                id: 'b-3',
                name: '10K Warrior',
                description: 'Reach 10,000 steps in a single day',
                unlocked: m.maxDailySteps >= 10000,
                icon: 'military_tech',
            },
            {
                id: 'b-4',
                name: '3-Day Streak',
                description: 'Meet your daily step goal 3 days in a row',
                unlocked: m.bestStreak >= 3,
                icon: 'local_fire_department',
            },
            {
                id: 'b-5',
                name: '7-Day Streak',
                description: 'Meet your daily step goal 7 days in a row',
                unlocked: m.bestStreak >= 7,
                icon: 'local_fire_department',
            },
            {
                id: 'b-6',
                name: '25K Explorer',
                description: 'Walk 25 km in total distance',
                unlocked: totalKm >= 25,
                icon: 'emoji_events',
            },
            {
                id: 'b-7',
                name: 'Centurion',
                description: 'Log 100,000 cumulative steps',
                unlocked: m.totalSteps >= 100000,
                icon: 'military_tech',
            },
        ];
    }
    async getVirtualJourney(userId) {
        return {
            journeyName: 'Virtual Trek Across India',
            totalDistanceKm: 3200,
            completedDistanceKm: 428.5,
            currentCheckpoint: 'Jaipur Fortresses',
            nextCheckpoint: 'Agra Taj Overlook',
            progressPercent: 13.4,
            checkpoints: [
                { name: 'Kashmir Foothills', distanceKm: 0, reached: true },
                { name: 'Amritsar Gateway', distanceKm: 180, reached: true },
                { name: 'Jaipur Fortresses', distanceKm: 420, reached: true },
                { name: 'Agra Taj Overlook', distanceKm: 660, reached: false },
                { name: 'Varanasi Ghats', distanceKm: 1200, reached: false },
                { name: 'Kolkata Bridges', distanceKm: 1850, reached: false },
                { name: 'Kanyakumari Coast', distanceKm: 3200, reached: false },
            ],
        };
    }
    async updateAvatar(userId, avatarConfig) {
        return this.prisma.userGamification.upsert({
            where: { userId },
            update: { avatarConfig },
            create: { userId, avatarConfig },
        });
    }
};
exports.GamificationService = GamificationService;
exports.GamificationService = GamificationService = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [prisma_service_1.PrismaService])
], GamificationService);
//# sourceMappingURL=gamification.service.js.map