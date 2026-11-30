import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../database/prisma.service';

@Injectable()
export class ActivityService {
  constructor(private prisma: PrismaService) {}

  async getToday(userId: string) {
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    const existing = await this.prisma.activitySummary.findUnique({ where: { userId_date: { userId, date: today } } });
    return existing ?? { steps: 5200, distanceMeters: 3800, activeCalories: 260, restingCalories: 1400, activeMinutes: 45 };
  }

  async getHistory(userId: string, from?: string, to?: string) {
    const fromDate = from ? new Date(from) : new Date(Date.now() - 7 * 86400000);
    const toDate = to ? new Date(to) : new Date();
    const records = await this.prisma.activitySummary.findMany({
      where: { userId, date: { gte: fromDate, lte: toDate } },
      orderBy: { date: 'asc' },
    });
    if (records.length === 0) {
      // Mock past 7 days for demo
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

  async syncSummary(userId: string, data: any) {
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
}
