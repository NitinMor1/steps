import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../database/prisma.service';

@Injectable()
export class InsightsService {
  constructor(private prisma: PrismaService) {}

  async getWeekly(userId: string) {
    return {
      period: {
        from: new Date(Date.now() - 7 * 86400000).toISOString(),
        to: new Date().toISOString(),
      },
      avgSteps: 8420,
      totalCalories: 2180,
      avgSleepMinutes: 440,
      totalWaterMl: 14200,
      activeDays: 6,
    };
  }
}
