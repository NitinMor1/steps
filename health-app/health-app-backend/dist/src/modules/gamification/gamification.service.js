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
    async getUserStats(userId) {
        let gamification = await this.prisma.userGamification.findUnique({
            where: { userId },
        });
        if (!gamification) {
            gamification = await this.prisma.userGamification.create({
                data: {
                    userId,
                    level: 12,
                    currentXp: 3450,
                    nextLevelXp: 5000,
                    coins: 480,
                    currentStreak: 7,
                    bestStreak: 14,
                    avatarConfig: {
                        skin: 'classic',
                        outfit: 'cyber_runner',
                        accessory: 'gold_visor',
                    },
                },
            });
        }
        const profile = await this.prisma.userProfile.findUnique({ where: { userId } });
        return {
            ...gamification,
            title: profile?.title || 'Trailblazer',
            profileFrame: profile?.profileFrame || 'frame_gold',
            streakActive: true,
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
        return [
            { id: 'b-1', name: 'First 5K', description: 'Crushed your first 5,000 daily steps', unlocked: true, icon: 'badge_5k' },
            { id: 'b-2', name: '10K Warrior', description: 'Reached 10,000 steps in a single day', unlocked: true, icon: 'badge_10k' },
            { id: 'b-3', name: '7-Day Streak', description: 'Met your daily step goal 7 days in a row', unlocked: true, icon: 'badge_streak' },
            { id: 'b-4', name: 'Night Walker', description: 'Logged 3,000 steps after 8:00 PM', unlocked: true, icon: 'badge_night' },
            { id: 'b-5', name: 'Battle Victor', description: 'Won a weekly group battle with your squad', unlocked: true, icon: 'badge_trophy' },
            { id: 'b-6', name: 'Weekend Beast', description: 'Walked 20,000 steps across Saturday & Sunday', unlocked: false, icon: 'badge_weekend' },
            { id: 'b-7', name: 'Centurion', description: 'Logged 100,000 cumulative steps', unlocked: true, icon: 'badge_centurion' },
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