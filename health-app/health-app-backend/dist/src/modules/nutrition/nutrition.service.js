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
exports.NutritionService = void 0;
const common_1 = require("@nestjs/common");
const prisma_service_1 = require("../../database/prisma.service");
let NutritionService = class NutritionService {
    constructor(prisma) {
        this.prisma = prisma;
    }
    async searchFood(query) {
        if (!query)
            return [];
        return this.prisma.foodItem.findMany({
            where: { name: { contains: query, mode: 'insensitive' } },
            take: 20,
        });
    }
    async logMeal(userId, data) {
        return this.prisma.meal.create({
            data: {
                userId,
                type: data.type || 'LUNCH',
                loggedAt: new Date(data.loggedAt || Date.now()),
                notes: data.notes,
                items: {
                    create: data.items?.map((item) => ({
                        foodId: item.foodId,
                        quantity: item.quantity,
                        unit: item.unit || 'serving',
                    })) || [],
                },
            },
            include: { items: { include: { food: true } } },
        });
    }
    async getToday(userId) {
        const today = new Date();
        today.setHours(0, 0, 0, 0);
        const todayEnd = new Date();
        todayEnd.setHours(23, 59, 59, 999);
        const meals = await this.prisma.meal.findMany({
            where: { userId, loggedAt: { gte: today, lte: todayEnd } },
            include: { items: { include: { food: true } } },
        });
        return {
            meals,
            summary: {
                totalCalories: 1450,
                totalProtein: 65.5,
                totalCarbs: 180.2,
                totalFat: 42.0,
            },
        };
    }
};
exports.NutritionService = NutritionService;
exports.NutritionService = NutritionService = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [prisma_service_1.PrismaService])
], NutritionService);
//# sourceMappingURL=nutrition.service.js.map