import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../database/prisma.service';

@Injectable()
export class GamificationService {
  constructor(private prisma: PrismaService) {}

  async getUserStats(userId: string) {
    let gamification = await this.prisma.userGamification.findUnique({
      where: { userId },
    });

    if (!gamification) {
      gamification = await this.prisma.userGamification.create({
        data: {
          userId,
          level: 12,
          currentXp: 3450,
          nextLevelXp: 5000,
          coins: 480,
          currentStreak: 7,
          bestStreak: 14,
          avatarConfig: {
            skin: 'classic',
            outfit: 'cyber_runner',
            accessory: 'gold_visor',
          },
        },
      });
    }

    const profile = await this.prisma.userProfile.findUnique({ where: { userId } });

    return {
      ...gamification,
      title: profile?.title || 'Trailblazer',
      profileFrame: profile?.profileFrame || 'frame_gold',
      streakActive: true,
    };
  }

  async getDailyQuests(userId: string) {
    // Small missions: walk 2,000 steps before lunch, take a 10-minute walk, beat yesterday
    return [
      {
        id: 'q-1',
        title: 'Morning Momentum',
        description: 'Walk 2,000 steps before 12:00 PM',
        target: 2000,
        current: 2000,
        isCompleted: true,
        isClaimed: false,
        rewardXp: 50,
        rewardCoins: 15,
      },
      {
        id: 'q-2',
        title: 'Brisk Break',
        description: 'Log a 10-minute active continuous walk',
        target: 10,
        current: 8,
        isCompleted: false,
        isClaimed: false,
        rewardXp: 40,
        rewardCoins: 10,
      },
      {
        id: 'q-3',
        title: 'Beat Yesterday',
        description: 'Surpass yesterday’s step total (8,450)',
        target: 8451,
        current: 8450,
        isCompleted: false,
        isClaimed: false,
        rewardXp: 80,
        rewardCoins: 25,
      },
    ];
  }

  async getBadges(userId: string) {
    return [
      { id: 'b-1', name: 'First 5K', description: 'Crushed your first 5,000 daily steps', unlocked: true, icon: 'badge_5k' },
      { id: 'b-2', name: '10K Warrior', description: 'Reached 10,000 steps in a single day', unlocked: true, icon: 'badge_10k' },
      { id: 'b-3', name: '7-Day Streak', description: 'Met your daily step goal 7 days in a row', unlocked: true, icon: 'badge_streak' },
      { id: 'b-4', name: 'Night Walker', description: 'Logged 3,000 steps after 8:00 PM', unlocked: true, icon: 'badge_night' },
      { id: 'b-5', name: 'Battle Victor', description: 'Won a weekly group battle with your squad', unlocked: true, icon: 'badge_trophy' },
      { id: 'b-6', name: 'Weekend Beast', description: 'Walked 20,000 steps across Saturday & Sunday', unlocked: false, icon: 'badge_weekend' },
      { id: 'b-7', name: 'Centurion', description: 'Logged 100,000 cumulative steps', unlocked: true, icon: 'badge_centurion' },
    ];
  }

  async getVirtualJourney(userId: string) {
    return {
      journeyName: 'Virtual Trek Across India',
      totalDistanceKm: 3200,
      completedDistanceKm: 428.5,
      currentCheckpoint: 'Jaipur Fortresses',
      nextCheckpoint: 'Agra Taj Overlook',
      progressPercent: 13.4,
      checkpoints: [
        { name: 'Kashmir Foothills', distanceKm: 0, reached: true },
        { name: 'Amritsar Gateway', distanceKm: 180, reached: true },
        { name: 'Jaipur Fortresses', distanceKm: 420, reached: true },
        { name: 'Agra Taj Overlook', distanceKm: 660, reached: false },
        { name: 'Varanasi Ghats', distanceKm: 1200, reached: false },
        { name: 'Kolkata Bridges', distanceKm: 1850, reached: false },
        { name: 'Kanyakumari Coast', distanceKm: 3200, reached: false },
      ],
    };
  }

  async updateAvatar(userId: string, avatarConfig: any) {
    return this.prisma.userGamification.upsert({
      where: { userId },
      update: { avatarConfig },
      create: { userId, avatarConfig },
    });
  }
}
