import { Module } from '@nestjs/common';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { ThrottlerModule } from '@nestjs/throttler';
import { ScheduleModule } from '@nestjs/schedule';
import { DatabaseModule } from './database/database.module';
import { AuthModule } from './modules/auth/auth.module';
import { UsersModule } from './modules/users/users.module';
import { ProfilesModule } from './modules/profiles/profiles.module';
import { GoalsModule } from './modules/goals/goals.module';
import { DevicesModule } from './modules/devices/devices.module';
import { HealthModule } from './modules/health/health.module';
import { ActivityModule } from './modules/activity/activity.module';
import { WorkoutsModule } from './modules/workouts/workouts.module';
import { HydrationModule } from './modules/hydration/hydration.module';
import { SleepModule } from './modules/sleep/sleep.module';
import { NutritionModule } from './modules/nutrition/nutrition.module';
import { WeightModule } from './modules/weight/weight.module';
import { InsightsModule } from './modules/insights/insights.module';
import { RemindersModule } from './modules/reminders/reminders.module';
import { NotificationsModule } from './modules/notifications/notifications.module';
import { AiAssistantModule } from './modules/ai-assistant/ai-assistant.module';
import { ChallengesModule } from './modules/challenges/challenges.module';
import { DashboardModule } from './modules/dashboard/dashboard.module';

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true, envFilePath: '.env' }),
    ThrottlerModule.forRootAsync({
      imports: [ConfigModule],
      useFactory: () => ({
        throttlers: [{ ttl: 60000, limit: 120 }],
      }),
    }),
    ScheduleModule.forRoot(),
    DatabaseModule,
    AuthModule,
    UsersModule,
    ProfilesModule,
    GoalsModule,
    DevicesModule,
    HealthModule,
    ActivityModule,
    WorkoutsModule,
    HydrationModule,
    SleepModule,
    NutritionModule,
    WeightModule,
    InsightsModule,
    RemindersModule,
    NotificationsModule,
    AiAssistantModule,
    ChallengesModule,
    DashboardModule,
  ],
})
export class AppModule {}
