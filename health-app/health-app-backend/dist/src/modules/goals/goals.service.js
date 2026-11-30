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
exports.GoalsService = void 0;
const common_1 = require("@nestjs/common");
const prisma_service_1 = require("../../database/prisma.service");
let GoalsService = class GoalsService {
    constructor(prisma) {
        this.prisma = prisma;
    }
    async findAll(userId) {
        const goals = await this.prisma.healthGoal.findMany({ where: { userId, isActive: true } });
        return goals.length ? goals : [
            { id: '1', metric: 'STEPS', target: 10000, unit: 'count' },
            { id: '2', metric: 'WATER', target: 2500, unit: 'ml' },
        ];
    }
    async setStepGoal(userId, target) {
        const existing = await this.prisma.healthGoal.findFirst({
            where: { userId, metric: 'STEPS', isActive: true },
        });
        if (existing) {
            return this.prisma.healthGoal.update({
                where: { id: existing.id },
                data: { target },
            });
        }
        return this.prisma.healthGoal.create({
            data: {
                userId,
                metric: 'STEPS',
                target,
                unit: 'STEPS',
            },
        });
    }
};
exports.GoalsService = GoalsService;
exports.GoalsService = GoalsService = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [prisma_service_1.PrismaService])
], GoalsService);
//# sourceMappingURL=goals.service.js.map