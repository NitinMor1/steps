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
}
