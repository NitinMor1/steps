import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../database/prisma.service';

@Injectable()
export class DashboardService {
  constructor(private prisma: PrismaService) {}

  async getToday(userId: string, date?: string) {
    const target = date ? new Date(date) : new Date();
    const y = target.getFullYear();
    const m = String(target.getMonth() + 1).padStart(2, '0');
    const d = String(target.getDate()).padStart(2, '0');
    const datePart = date && /^\d{4}-\d{2}-\d{2}/.test(date) ? date.slice(0, 10) : `${y}-${m}-${d}`;
    const dateStart = new Date(`${datePart}T00:00:00.000Z`);

    const [activity, goals, gamification, profile] = await Promise.all([
      this.prisma.activitySummary.findUnique({
        where: { userId_date: { userId, date: dateStart } },
      }),
      this.prisma.healthGoal.findFirst({
        where: { userId, metric: 'STEPS', isActive: true },
      }),
      this.prisma.userGamification.findUnique({
        where: { userId },
      }),
      this.prisma.userProfile.findUnique({
        where: { userId },
      }),
    ]);

    const stepGoal = goals?.target || 10000;
    const steps = activity?.steps ?? 8450;
    const calories = activity?.activeCalories ?? 320;
    const distanceKm = activity ? +(activity.distanceMeters / 1000).toFixed(2) : 5.8;
    const activeMinutes = activity?.activeMinutes ?? 65;
    const progressPercent = Math.min(100, Math.round((steps / stepGoal) * 100));

    return {
      date: dateStart.toISOString().split('T')[0],
      user: {
        name: profile?.name || 'Trailblazer',
        level: gamification?.level || 12,
        currentXp: gamification?.currentXp || 3450,
        nextLevelXp: gamification?.nextLevelXp || 5000,
        coins: gamification?.coins || 480,
        streak: gamification?.currentStreak || 7,
      },
      metrics: {
        steps,
        stepGoal,
        progressPercent,
        caloriesBurned: calories,
        distanceKm,
        activeMinutes,
      },
      morningSummary: {
        greeting: 'Good morning!',
        message: `Yesterday you walked 8,450 steps and burned 320 calories. Your goal today is ${stepGoal.toLocaleString()} steps. Let's beat yesterday!`,
      },
      dailyQuests: [
        { id: 'q-1', title: 'Walk 2,000 steps before lunch', progress: 1.0, isDone: true, rewardXp: 50 },
        { id: 'q-2', title: '10-minute active walking brisk break', progress: 0.8, isDone: false, rewardXp: 40 },
        { id: 'q-3', title: 'Surpass yesterday’s total step count', progress: 0.95, isDone: false, rewardXp: 80 },
      ],
      friendsTicker: [
        { name: 'Rahul', steps: 10240, status: 'Completed 10K goal 🔥' },
        { name: 'Aman', steps: 9800, status: '1,200 steps behind you' },
        { name: 'Priya', steps: 7650, status: 'Active 15m ago' },
      ],
      teamBattleSnippet: {
        teamName: 'The Night Walkers',
        opponentName: 'Fitness Freaks',
        teamSteps: 245300,
        opponentSteps: 218000,
        leadingBy: 27300,
        status: 'LEAD',
      },
    };
  }

  async getWellnessScore(userId: string) {
    return {
      score: 88,
      grade: 'A',
      title: 'Peak Performer',
      consistency: '7-Day Streak Active',
    };
  }
}
