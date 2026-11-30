import { Injectable, Logger } from '@nestjs/common';
import { PrismaService } from '../../database/prisma.service';

@Injectable()
export class ProfilesService {
  private readonly logger = new Logger(ProfilesService.name);

  constructor(private prisma: PrismaService) {}

  async getProfile(userId: string) {
    return this.prisma.userProfile.findUnique({ where: { userId } });
  }

  async updateProfile(userId: string, data: any) {
    this.logger.log(`Updating profile for user ${userId}: ${JSON.stringify(data)}`);
    const formattedData: any = {};

    if (data.name !== undefined) formattedData.name = String(data.name);
    if (data.gender !== undefined) formattedData.gender = String(data.gender);
    if (data.heightCm !== undefined && data.heightCm !== null) {
      formattedData.heightCm = Number(data.heightCm);
    }
    if (data.avatarUrl !== undefined) formattedData.avatarUrl = String(data.avatarUrl);
    if (data.title !== undefined) formattedData.title = String(data.title);
    if (data.profileFrame !== undefined) formattedData.profileFrame = String(data.profileFrame);

    if (data.dob !== undefined && data.dob !== null) {
      const parsed = new Date(data.dob);
      if (!isNaN(parsed.getTime())) {
        formattedData.dob = parsed;
      }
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
