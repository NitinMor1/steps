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
exports.WorkoutsService = void 0;
const common_1 = require("@nestjs/common");
const prisma_service_1 = require("../../database/prisma.service");
let WorkoutsService = class WorkoutsService {
    constructor(prisma) {
        this.prisma = prisma;
    }
    async create(userId, data) {
        return this.prisma.workout.create({
            data: {
                userId,
                type: data.type || 'WALKING',
                startedAt: new Date(data.startedAt || Date.now()),
                endedAt: new Date(data.endedAt || Date.now()),
                durationSec: data.durationSec || 1800,
                distanceMeters: data.distanceMeters,
                calories: data.calories,
                notes: data.notes,
            },
        });
    }
    async findAll(userId) {
        return this.prisma.workout.findMany({
            where: { userId },
            orderBy: { startedAt: 'desc' },
            take: 20,
        });
    }
    async findOne(userId, id) {
        const w = await this.prisma.workout.findUnique({ where: { id } });
        if (!w)
            throw new common_1.NotFoundException('Workout not found');
        if (w.userId !== userId)
            throw new common_1.ForbiddenException();
        return w;
    }
};
exports.WorkoutsService = WorkoutsService;
exports.WorkoutsService = WorkoutsService = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [prisma_service_1.PrismaService])
], WorkoutsService);
//# sourceMappingURL=workouts.service.js.map