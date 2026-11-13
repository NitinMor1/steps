import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../database/prisma.service';

@Injectable()
export class NutritionService {
  constructor(private prisma: PrismaService) {}

  async searchFood(query: string) {
    if (!query) return [];
    return this.prisma.foodItem.findMany({
      where: { name: { contains: query, mode: 'insensitive' } },
      take: 20,
    });
  }

  async logMeal(userId: string, data: any) {
    return this.prisma.meal.create({
      data: {
        userId,
        type: data.type || 'LUNCH',
        loggedAt: new Date(data.loggedAt || Date.now()),
        notes: data.notes,
        items: {
          create: data.items?.map((item: any) => ({
            foodId: item.foodId,
            quantity: item.quantity,
            unit: item.unit || 'serving',
          })) || [],
        },
      },
      include: { items: { include: { food: true } } },
    });
  }

  async getToday(userId: string) {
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
}
