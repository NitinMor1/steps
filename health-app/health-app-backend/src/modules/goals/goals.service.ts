import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../database/prisma.service';

@Injectable()
export class GoalsService {
  constructor(private prisma: PrismaService) {}

  async findAll(userId: string) {
    const goals = await this.prisma.healthGoal.findMany({ where: { userId, isActive: true } });
    return goals.length ? goals : [
      { id: '1', metric: 'STEPS', target: 10000, unit: 'count' },
      { id: '2', metric: 'WATER', target: 2500, unit: 'ml' },
    ];
  }

  async setStepGoal(userId: string, target: number) {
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
}
