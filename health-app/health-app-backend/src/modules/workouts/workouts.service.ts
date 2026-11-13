import { Injectable, NotFoundException, ForbiddenException } from '@nestjs/common';
import { PrismaService } from '../../database/prisma.service';

@Injectable()
export class WorkoutsService {
  constructor(private prisma: PrismaService) {}

  async create(userId: string, data: any) {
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

  async findAll(userId: string) {
    return this.prisma.workout.findMany({
      where: { userId },
      orderBy: { startedAt: 'desc' },
      take: 20,
    });
  }

  async findOne(userId: string, id: string) {
    const w = await this.prisma.workout.findUnique({ where: { id } });
    if (!w) throw new NotFoundException('Workout not found');
    if (w.userId !== userId) throw new ForbiddenException();
    return w;
  }
}
