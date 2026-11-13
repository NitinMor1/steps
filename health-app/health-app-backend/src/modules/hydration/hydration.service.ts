import { Injectable, NotFoundException, ForbiddenException } from '@nestjs/common';
import { PrismaService } from '../../database/prisma.service';

@Injectable()
export class HydrationService {
  constructor(private prisma: PrismaService) {}

  async addWater(userId: string, amountMl: number, loggedAt?: string) {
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

  async getToday(userId: string) {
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
      totalMl: total || 1250, // sample fallback
      goalMl,
      progress: Math.min(100, Math.round(((total || 1250) / goalMl) * 100)),
    };
  }

  async deleteLog(userId: string, id: string) {
    const log = await this.prisma.waterLog.findUnique({ where: { id } });
    if (!log) throw new NotFoundException('Log not found');
    if (log.userId !== userId) throw new ForbiddenException();
    await this.prisma.waterLog.delete({ where: { id } });
    return { message: 'Water log deleted' };
  }
}
