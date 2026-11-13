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
exports.DashboardService = void 0;
const common_1 = require("@nestjs/common");
const prisma_service_1 = require("../../database/prisma.service");
let DashboardService = class DashboardService {
    constructor(prisma) {
        this.prisma = prisma;
    }
    async getToday(userId, date) {
        const targetDate = date ? new Date(date) : new Date();
        const dateStart = new Date(targetDate);
        dateStart.setHours(0, 0, 0, 0);
        const dateEnd = new Date(targetDate);
        dateEnd.setHours(23, 59, 59, 999);
        const [activity, water, sleep, goals, latestWeight, insight] = await Promise.all([
            this.prisma.activitySummary.findUnique({
                where: { userId_date: { userId, date: dateStart } },
            }),
            this.prisma.waterLog.aggregate({
                where: { userId, loggedAt: { gte: dateStart, lte: dateEnd } },
                _sum: { amountMl: true },
            }),
            this.prisma.sleepSession.findFirst({
                where: { userId, startedAt: { gte: new Date(dateStart.getTime() - 12 * 3600 * 1000), lte: dateEnd } },
                orderBy: { startedAt: 'desc' },
            }),
            this.prisma.healthGoal.findMany({
                where: { userId, isActive: true },
            }),
            this.prisma.weightLog.findFirst({
                where: { userId },
                orderBy: { loggedAt: 'desc' },
            }),
            this.prisma.dailyInsight.findUnique({
                where: { userId_date: { userId, date: dateStart } },
            }),
        ]);
        const stepGoal = goals.find((g) => g.metric === 'STEPS')?.target || 10000;
        const waterGoal = goals.find((g) => g.metric === 'WATER')?.target || 2500;
        const steps = activity?.steps ?? 0;
        const waterConsumed = water._sum.amountMl ?? 0;
        return {
            date: dateStart.toISOString().split('T')[0],
            steps: {
                value: steps,
                goal: stepGoal,
                progress: Math.min(100, Math.round((steps / stepGoal) * 100)),
            },
            distance: {
                value: activity ? +(activity.distanceMeters / 1000).toFixed(2) : 0,
                unit: 'km',
            },
            calories: {
                active: activity?.activeCalories ?? 0,
                resting: activity?.restingCalories ?? 1450,
                unit: 'kcal',
            },
            water: {
                consumed: waterConsumed,
                goal: waterGoal,
                unit: 'ml',
                progress: Math.min(100, Math.round((waterConsumed / waterGoal) * 100)),
            },
            sleep: {
                durationMinutes: sleep ? Math.round(sleep.durationSec / 60) : 420,
                startedAt: sleep?.startedAt ?? null,
                endedAt: sleep?.endedAt ?? null,
            },
            weight: {
                value: latestWeight?.weightKg ?? 70.0,
                unit: 'kg',
            },
            wellnessScore: insight?.score ?? 78,
            dataStatus: {
                activity: activity ? 'AVAILABLE' : 'ESTIMATED',
                sleep: sleep ? 'AVAILABLE' : 'ESTIMATED',
            },
        };
    }
    async getWellnessScore(userId) {
        const today = new Date();
        today.setHours(0, 0, 0, 0);
        const insight = await this.prisma.dailyInsight.findUnique({
            where: { userId_date: { userId, date: today } },
        });
        return insight ?? { score: 78, breakdown: { activity: 25, hydration: 12, sleep: 22, habits: 19 }, summary: 'Great start to the day! Keep moving.' };
    }
};
exports.DashboardService = DashboardService;
exports.DashboardService = DashboardService = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [prisma_service_1.PrismaService])
], DashboardService);
//# sourceMappingURL=dashboard.service.js.map