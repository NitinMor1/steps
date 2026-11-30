import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../database/prisma.service';

@Injectable()
export class ChallengesService {
  constructor(private prisma: PrismaService) {}

  async getActiveChallenges(userId: string) {
    return [
      {
        id: 'c-1',
        title: 'Daily 5K Sprint',
        description: 'Walk 5,000 steps today to kickstart healthy movement.',
        type: 'DAILY_5K',
        target: 5000,
        currentProgress: 5000,
        isCompleted: true,
        rewardXp: 75,
        rewardCoins: 15,
        category: 'DAILY',
        participantsCount: 1420,
      },
      {
        id: 'c-2',
        title: '10K Warrior',
        description: 'Conquer 10,000 steps and claim your warrior status.',
        type: 'WARRIOR_10K',
        target: 10000,
        currentProgress: 8450,
        isCompleted: false,
        rewardXp: 150,
        rewardCoins: 30,
        category: 'DAILY',
        participantsCount: 890,
      },
      {
        id: 'c-3',
        title: '7-Day Streak Master',
        description: 'Reach your daily goal 7 days in a row. Consistency is king.',
        type: 'STREAK_7_DAY',
        target: 7,
        currentProgress: 6,
        isCompleted: false,
        rewardXp: 300,
        rewardCoins: 75,
        category: 'STREAK',
        participantsCount: 412,
      },
      {
        id: 'c-4',
        title: 'Weekend Warrior',
        description: 'Log 20,000 total steps across Saturday & Sunday.',
        type: 'WEEKEND_WARRIOR',
        target: 20000,
        currentProgress: 14200,
        isCompleted: false,
        rewardXp: 250,
        rewardCoins: 50,
        category: 'WEEKEND',
        participantsCount: 650,
      },
      {
        id: 'c-5',
        title: 'Squad Showdown: Team Battle',
        description: 'The Night Walkers vs Fitness Freaks! Every step counts.',
        type: 'TEAM_BATTLE',
        target: 250000,
        currentProgress: 245000,
        isCompleted: false,
        rewardXp: 500,
        rewardCoins: 120,
        category: 'GROUP',
        participantsCount: 28,
      },
      {
        id: 'c-6',
        title: 'Monthly Step Champion',
        description: 'Compete for the highest overall step count this month.',
        type: 'MONTHLY_CHAMPION',
        target: 300000,
        currentProgress: 184500,
        isCompleted: false,
        rewardXp: 1000,
        rewardCoins: 300,
        category: 'GLOBAL',
        participantsCount: 3820,
      },
    ];
  }

  async joinChallenge(userId: string, challengeId: string) {
    return {
      success: true,
      challengeId,
      message: 'Joined challenge successfully! Step counting is now linked.',
    };
  }
}
