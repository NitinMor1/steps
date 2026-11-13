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
exports.HydrationService = void 0;
const common_1 = require("@nestjs/common");
const prisma_service_1 = require("../../database/prisma.service");
let HydrationService = class HydrationService {
    constructor(prisma) {
        this.prisma = prisma;
    }
    async addWater(userId, amountMl, loggedAt) {
        const log = await this.prisma.waterLog.create({
            data: {
                userId,
                amountMl,
                loggedAt: loggedAt ? new Date(loggedAt) : new Date(),
            },
        });
        const today = new Date();
        today.setHours(0, 0, 0, 0);
        const todayEnd = new Date();
        todayEnd.setHours(23, 59, 59, 999);
        const total = await this.prisma.waterLog.aggregate({
            where: { userId, loggedAt: { gte: today, lte: todayEnd } },
            _sum: { amountMl: true },
        });
        const goal = await this.prisma.healthGoal.findFirst({ where: { userId, metric: 'WATER', isActive: true } });
        return {
            id: log.id,
            amountMl: log.amountMl,
            totalTodayMl: total._sum.amountMl ?? 0,
            goalMl: goal?.target ?? 2500,
        };
    }
    async getToday(userId) {
        const today = new Date();
        today.setHours(0, 0, 0, 0);
        const todayEnd = new Date();
        todayEnd.setHours(23, 59, 59, 999);
        const logs = await this.prisma.waterLog.findMany({
            where: { userId, loggedAt: { gte: today, lte: todayEnd } },
            orderBy: { loggedAt: 'desc' },
        });
        const total = logs.reduce((sum, l) => sum + l.amountMl, 0);
        const goal = await this.prisma.healthGoal.findFirst({ where: { userId, metric: 'WATER', isActive: true } });
        const goalMl = goal?.target ?? 2500;
        return {
            logs,
            totalMl: total || 1250,
            goalMl,
            progress: Math.min(100, Math.round(((total || 1250) / goalMl) * 100)),
        };
    }
    async deleteLog(userId, id) {
        const log = await this.prisma.waterLog.findUnique({ where: { id } });
        if (!log)
            throw new common_1.NotFoundException('Log not found');
        if (log.userId !== userId)
            throw new common_1.ForbiddenException();
        await this.prisma.waterLog.delete({ where: { id } });
        return { message: 'Water log deleted' };
    }
};
exports.HydrationService = HydrationService;
exports.HydrationService = HydrationService = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [prisma_service_1.PrismaService])
], HydrationService);
//# sourceMappingURL=hydration.service.js.map