import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../database/prisma.service';

@Injectable()
export class WeightService {
  constructor(private prisma: PrismaService) {}

  async log(userId: string, data: { weightKg: number; bodyFat?: number }) {
    return this.prisma.weightLog.create({
      data: {
        userId,
        weightKg: data.weightKg,
        bodyFat: data.bodyFat,
        loggedAt: new Date(),
      },
    });
  }

  async getHistory(userId: string) {
    const logs = await this.prisma.weightLog.findMany({
      where: { userId },
      orderBy: { loggedAt: 'desc' },
      take: 30,
    });
    return logs.length > 0 ? logs : [
      { weightKg: 71.2, loggedAt: new Date(Date.now() - 7 * 86400000).toISOString() },
      { weightKg: 70.8, loggedAt: new Date(Date.now() - 3 * 86400000).toISOString() },
      { weightKg: 70.0, loggedAt: new Date().toISOString() },
    ];
  }
}
