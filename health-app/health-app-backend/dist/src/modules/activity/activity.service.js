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
    toDateOnly(dateInput) {
        if (dateInput instanceof Date) {
            const y = dateInput.getFullYear();
            const m = String(dateInput.getMonth() + 1).padStart(2, '0');
            const d = String(dateInput.getDate()).padStart(2, '0');
            return new Date(`${y}-${m}-${d}T00:00:00.000Z`);
        }
        if (typeof dateInput === 'string' && dateInput.trim().length > 0) {
            const datePart = dateInput.trim().slice(0, 10);
            if (/^\d{4}-\d{2}-\d{2}$/.test(datePart)) {
                return new Date(`${datePart}T00:00:00.000Z`);
            }
            const parsed = new Date(dateInput);
            if (!Number.isNaN(parsed.getTime())) {
                return this.toDateOnly(parsed);
            }
        }
        return this.toDateOnly(new Date());
    }
    async getToday(userId, date) {
        const today = this.toDateOnly(date);
        const existing = await this.prisma.activitySummary.findUnique({
            where: { userId_date: { userId, date: today } },
        });
        return (existing ?? {
            date: today,
            steps: 0,
            distanceMeters: 0,
            activeCalories: 0,
            restingCalories: 0,
            activeMinutes: 0,
        });
    }
    async getHistory(userId, from, to) {
        const defaultFrom = new Date(Date.now() - 30 * 86400000);
        const fromDate = from ? this.toDateOnly(from) : this.toDateOnly(defaultFrom);
        const toDate = to ? this.toDateOnly(to) : this.toDateOnly();
        const records = await this.prisma.activitySummary.findMany({
            where: { userId, date: { gte: fromDate, lte: toDate } },
            orderBy: { date: 'asc' },
        });
        return records;
    }
    async syncSummary(userId, data) {
        const date = this.toDateOnly(data.date);
        const existing = await this.prisma.activitySummary.findUnique({
            where: { userId_date: { userId, date } },
        });
        const incomingSteps = data.steps !== undefined ? Math.max(0, Math.round(Number(data.steps))) : undefined;
        const steps = incomingSteps !== undefined
            ? Math.max(existing?.steps ?? 0, incomingSteps)
            : existing?.steps ?? 0;
        const distanceMeters = data.distanceMeters !== undefined
            ? Math.max(existing?.distanceMeters ?? 0, Number(data.distanceMeters))
            : existing?.distanceMeters ?? Math.round(steps * 0.76 * 100) / 100;
        const activeCalories = data.activeCalories !== undefined
            ? Math.max(existing?.activeCalories ?? 0, Number(data.activeCalories))
            : existing?.activeCalories ?? Math.round(steps * 0.04 * 10) / 10;
        const activeMinutes = data.activeMinutes !== undefined
            ? Math.max(existing?.activeMinutes ?? 0, Math.round(Number(data.activeMinutes)))
            : existing?.activeMinutes ?? Math.round(steps / 100);
        return this.prisma.activitySummary.upsert({
            where: { userId_date: { userId, date } },
            update: {
                steps,
                distanceMeters,
                activeCalories,
                activeMinutes,
            },
            create: {
                userId,
                date,
                steps,
                distanceMeters,
                activeCalories,
                activeMinutes,
            },
        });
    }
    async getMealCheckins(userId, from, to) {
        const defaultFrom = new Date(Date.now() - 14 * 86400000);
        const fromDate = from ? this.toDateOnly(from) : this.toDateOnly(defaultFrom);
        const toDate = to ? this.toDateOnly(to) : this.toDateOnly();
        return this.prisma.mealCheckin.findMany({
            where: { userId, date: { gte: fromDate, lte: toDate } },
            orderBy: [{ date: 'desc' }, { updatedAt: 'desc' }],
        });
    }
    async upsertMealCheckin(userId, data) {
        const date = this.toDateOnly(data.date);
        const slot = String(data.slot ?? '').trim();
        const optionId = String(data.optionId ?? '').trim();
        const optionTitle = String(data.optionTitle ?? optionId).trim();
        const approxCalories = Math.max(0, Math.round(Number(data.approxCalories ?? 0)));
        const isSkipped = Boolean(data.isSkipped);
        if (!slot || !optionId) {
            throw new Error('slot and optionId are required');
        }
        return this.prisma.mealCheckin.upsert({
            where: { userId_date_slot: { userId, date, slot } },
            update: {
                optionId,
                optionTitle,
                approxCalories,
                isSkipped,
            },
            create: {
                userId,
                date,
                slot,
                optionId,
                optionTitle,
                approxCalories,
                isSkipped,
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