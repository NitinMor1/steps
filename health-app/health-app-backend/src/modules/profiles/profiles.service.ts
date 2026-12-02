import { BadRequestException, Injectable, Logger } from '@nestjs/common';
import { PrismaService } from '../../database/prisma.service';

@Injectable()
export class ProfilesService {
  private readonly logger = new Logger(ProfilesService.name);

  constructor(private prisma: PrismaService) {}

  async getProfile(userId: string) {
    return this.prisma.userProfile.findUnique({ where: { userId } });
  }

  async updateProfile(userId: string, data: any) {
    this.logger.log(`Updating profile for user ${userId}`);
    const formattedData: any = {};

    if (data.name !== undefined) {
      formattedData.name = String(data.name).trim();
      if (!formattedData.name || formattedData.name.length > 70) throw new BadRequestException('name must contain 1 to 70 characters');
    }
    if (data.gender !== undefined) {
      formattedData.gender = String(data.gender).toUpperCase();
      if (!['MALE', 'FEMALE', 'OTHER'].includes(formattedData.gender)) throw new BadRequestException('gender must be MALE, FEMALE, or OTHER');
    }
    const ranges = {
      heightCm: [80, 250],
      currentWeightKg: [20, 500],
      targetWeightKg: [20, 500],
      waistCm: [30, 250],
      bodyFatPercent: [2, 75],
    } as const;
    for (const field of Object.keys(ranges) as (keyof typeof ranges)[]) {
      if (data[field] !== undefined) {
        const value = data[field] === null ? null : Number(data[field]);
        const [min, max] = ranges[field];
        if (value !== null && (!Number.isFinite(value) || value < min || value > max)) {
          throw new BadRequestException(`${field} must be between ${min} and ${max}`);
        }
        formattedData[field] = value;
      }
    }
    if (data.activityLevel !== undefined) {
      formattedData.activityLevel = String(data.activityLevel).toUpperCase();
      if (!['SEDENTARY', 'LIGHTLY_ACTIVE', 'MODERATELY_ACTIVE', 'VERY_ACTIVE'].includes(formattedData.activityLevel)) {
        throw new BadRequestException('activityLevel is invalid');
      }
    }
    if (data.avatarUrl !== undefined) formattedData.avatarUrl = String(data.avatarUrl);
    if (data.title !== undefined) formattedData.title = String(data.title);
    if (data.profileFrame !== undefined) formattedData.profileFrame = String(data.profileFrame);

    if (data.dob !== undefined && data.dob !== null) {
      const parsed = new Date(data.dob);
      if (isNaN(parsed.getTime()) || parsed.getTime() > Date.now()) throw new BadRequestException('dob must be a valid past date');
      formattedData.dob = parsed;
    }

    try {
      const result = await this.prisma.userProfile.upsert({
        where: { userId },
        update: formattedData,
        create: {
          userId,
          name: formattedData.name ?? 'User',
          ...formattedData,
        },
      });
      this.logger.log(`✅ Profile updated successfully for user ${userId}`);
      return result;
    } catch (error) {
      this.logger.error(`❌ Error updating profile for user ${userId}: ${error.message}`, error.stack);
      throw error;
    }
  }

  async getWeightRecords(userId: string) {
    return this.prisma.weightRecord.findMany({
      where: { userId },
      orderBy: { recordedAt: 'desc' },
      take: 500,
    });
  }

  async addWeightRecord(userId: string, data: any) {
    const weightKg = Number(data.weightKg);
    if (!Number.isFinite(weightKg) || weightKg < 20 || weightKg > 500) {
      throw new BadRequestException('weightKg must be between 20 and 500');
    }
    const recordedAt = data.recordedAt ? new Date(data.recordedAt) : new Date();
    if (Number.isNaN(recordedAt.getTime()) || recordedAt.getTime() > Date.now()) throw new BadRequestException('recordedAt must be a valid date not in the future');
    const bodyFatPercent = data.bodyFatPercent == null ? null : Number(data.bodyFatPercent);
    if (bodyFatPercent !== null && (!Number.isFinite(bodyFatPercent) || bodyFatPercent < 2 || bodyFatPercent > 75)) {
      throw new BadRequestException('bodyFatPercent must be between 2 and 75');
    }

    return this.prisma.$transaction(async (tx) => {
      const record = await tx.weightRecord.create({
        data: { userId, weightKg, bodyFatPercent, recordedAt },
      });
      await tx.userProfile.upsert({
        where: { userId },
        update: { currentWeightKg: weightKg, ...(bodyFatPercent != null && { bodyFatPercent }) },
        create: {
          userId,
          name: 'User',
          currentWeightKg: weightKg,
          ...(bodyFatPercent != null && { bodyFatPercent }),
        },
      });
      return record;
    });
  }

  async getPreferences(userId: string) {
    return this.prisma.userPreference.findUnique({ where: { userId } });
  }

  async updatePreferences(userId: string, data: any) {
    return this.prisma.userPreference.upsert({
      where: { userId },
      update: data,
      create: { userId, ...data },
    });
  }
}
