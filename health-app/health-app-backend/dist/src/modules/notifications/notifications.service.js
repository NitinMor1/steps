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
exports.NotificationsService = void 0;
const common_1 = require("@nestjs/common");
const prisma_service_1 = require("../../database/prisma.service");
let NotificationsService = class NotificationsService {
    constructor(prisma) {
        this.prisma = prisma;
    }
    async getSmartFeed(userId) {
        return [
            {
                id: 'notif-1',
                type: 'MORNING_BRIEFING',
                time: '8:00 AM',
                title: 'Morning Briefing ☀️',
                body: 'Good morning! Yesterday you walked 8,450 steps and burned 320 calories. Your goal today is 10,000 steps. Let\'s beat yesterday!',
                createdAt: new Date().toISOString(),
            },
            {
                id: 'notif-2',
                type: 'FRIEND_UPDATE',
                time: '2:30 PM',
                title: 'Friend Alert 🏃',
                body: 'Aman just completed 10,000 steps. You are only 1,200 steps behind him. Can you catch up?',
                createdAt: new Date().toISOString(),
            },
            {
                id: 'notif-3',
                type: 'BATTLE_REMINDER',
                time: '7:00 PM',
                title: 'Squad Battle Alert ⚔️',
                body: 'Your team (The Night Walkers) needs 5,000 more steps to lock down this week\'s battle victory!',
                createdAt: new Date().toISOString(),
            },
            {
                id: 'notif-4',
                type: 'DAILY_SUMMARY',
                time: '9:00 PM',
                title: 'Daily Wrap-up 🌟',
                body: 'Amazing! You walked 9,250 steps today. Just 750 away from your 10,000 goal. Take a quick evening stroll!',
                createdAt: new Date().toISOString(),
            },
        ];
    }
    async getPreferences(userId) {
        const prefs = await this.prisma.userPreference.findUnique({ where: { userId } });
        return {
            notificationsOn: prefs?.notificationsOn ?? true,
            morningBriefingEnabled: prefs?.morningBriefingEnabled ?? true,
            friendAlertsEnabled: prefs?.friendAlertsEnabled ?? true,
            battleRemindersEnabled: prefs?.battleRemindersEnabled ?? true,
            dailySummaryEnabled: prefs?.dailySummaryEnabled ?? true,
            morningBriefingTime: prefs?.morningBriefingTime ?? '08:00',
            dailySummaryTime: prefs?.dailySummaryTime ?? '21:00',
        };
    }
    async updatePreferences(userId, data) {
        return this.prisma.userPreference.upsert({
            where: { userId },
            update: data,
            create: { userId, ...data },
        });
    }
};
exports.NotificationsService = NotificationsService;
exports.NotificationsService = NotificationsService = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [prisma_service_1.PrismaService])
], NotificationsService);
//# sourceMappingURL=notifications.service.js.map