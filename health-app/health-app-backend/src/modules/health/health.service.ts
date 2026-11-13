import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../database/prisma.service';
@Injectable()
export class HealthService {
  constructor(private prisma: PrismaService) {}
  async syncRecords(userId: string, platform: string, records: any[]) {
    return { accepted: records?.length || 0, duplicates: 0, syncStatus: 'SUCCESS' };
  }
}
