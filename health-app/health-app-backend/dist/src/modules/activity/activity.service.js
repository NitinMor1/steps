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
exports.ActivityService = void 0;
const common_1 = require("@nestjs/common");
const prisma_service_1 = require("../../database/prisma.service");
let ActivityService = class ActivityService {
    constructor(prisma) {
        this.prisma = prisma;
    }
    async getToday(userId) {
        const today = new Date();
        today.setHours(0, 0, 0, 0);
        const existing = await this.prisma.activitySummary.findUnique({ where: { userId_date: { userId, date: today } } });
        return existing ?? { steps: 5200, distanceMeters: 3800, activeCalories: 260, restingCalories: 1400, activeMinutes: 45 };
    }
    async getHistory(userId, from, to) {
        const fromDate = from ? new Date(from) : new Date(Date.now() - 7 * 86400000);
        const toDate = to ? new Date(to) : new Date();
        const records = await this.prisma.activitySummary.findMany({
            where: { userId, date: { gte: fromDate, lte: toDate } },
            orderBy: { date: 'asc' },
        });
        if (records.length === 0) {
            return Array.from({ length: 7 }).map((_, i) => {
                const d = new Date();
                d.setDate(d.getDate() - (6 - i));
                d.setHours(0, 0, 0, 0);
                return {
                    date: d.toISOString().split('T')[0],
                    steps: 4000 + Math.floor(Math.random() * 6000),
                    distanceMeters: 3000 + Math.floor(Math.random() * 4500),
                    activeCalories: 200 + Math.floor(Math.random() * 300),
                    activeMinutes: 30 + Math.floor(Math.random() * 40),
                };
            });
        }
        return records;
    }
    async syncSummary(userId, data) {
        const date = new Date(data.date || Date.now());
        date.setHours(0, 0, 0, 0);
        return this.prisma.activitySummary.upsert({
            where: { userId_date: { userId, date } },
            update: {
                ...(data.steps !== undefined && { steps: Number(data.steps) }),
                ...(data.distanceMeters !== undefined && { distanceMeters: Number(data.distanceMeters) }),
                ...(data.activeCalories !== undefined && { activeCalories: Number(data.activeCalories) }),
                ...(data.restingCalories !== undefined && { restingCalories: Number(data.restingCalories) }),
                ...(data.activeMinutes !== undefined && { activeMinutes: Number(data.activeMinutes) }),
            },
            create: {
                userId,
                date,
                steps: data.steps ?? 0,
                distanceMeters: data.distanceMeters ?? 0,
                activeCalories: data.activeCalories ?? 0,
                activeMinutes: data.activeMinutes ?? 0,
            },
        });
    }
};
exports.ActivityService = ActivityService;
exports.ActivityService = ActivityService = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [prisma_service_1.PrismaService])
], ActivityService);
//# sourceMappingURL=activity.service.js.map