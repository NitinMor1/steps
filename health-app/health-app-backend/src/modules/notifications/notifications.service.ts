import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../database/prisma.service';

@Injectable()
export class NotificationsService {
  constructor(private prisma: PrismaService) {}

  async getSmartFeed(userId: string) {
    return [
      {
        id: 'notif-1',
        type: 'MORNING_BRIEFING',
        time: '8:00 AM',
        title: 'Morning Briefing ☀️',
        body: 'Good morning! Yesterday you walked 8,450 steps and burned 320 calories. Your goal today is 10,000 steps. Let\'s beat yesterday!',
        createdAt: new Date().toISOString(),
      },
      {
        id: 'notif-2',
        type: 'FRIEND_UPDATE',
        time: '2:30 PM',
        title: 'Friend Alert 🏃',
        body: 'Aman just completed 10,000 steps. You are only 1,200 steps behind him. Can you catch up?',
        createdAt: new Date().toISOString(),
      },
      {
        id: 'notif-3',
        type: 'BATTLE_REMINDER',
        time: '7:00 PM',
        title: 'Squad Battle Alert ⚔️',
        body: 'Your team (The Night Walkers) needs 5,000 more steps to lock down this week\'s battle victory!',
        createdAt: new Date().toISOString(),
      },
      {
        id: 'notif-4',
        type: 'DAILY_SUMMARY',
        time: '9:00 PM',
        title: 'Daily Wrap-up 🌟',
        body: 'Amazing! You walked 9,250 steps today. Just 750 away from your 10,000 goal. Take a quick evening stroll!',
        createdAt: new Date().toISOString(),
      },
    ];
  }

  async getPreferences(userId: string) {
    const prefs = await this.prisma.userPreference.findUnique({ where: { userId } });
    return {
      notificationsOn: prefs?.notificationsOn ?? true,
      morningBriefingEnabled: prefs?.morningBriefingEnabled ?? true,
      friendAlertsEnabled: prefs?.friendAlertsEnabled ?? true,
      battleRemindersEnabled: prefs?.battleRemindersEnabled ?? true,
      dailySummaryEnabled: prefs?.dailySummaryEnabled ?? true,
      morningBriefingTime: prefs?.morningBriefingTime ?? '08:00',
      dailySummaryTime: prefs?.dailySummaryTime ?? '21:00',
    };
  }

  async updatePreferences(userId: string, data: any) {
    return this.prisma.userPreference.upsert({
      where: { userId },
      update: data,
      create: { userId, ...data },
    });
  }
}
