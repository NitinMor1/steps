"use strict";
var __decorate = (this && this.__decorate) || function (decorators, target, key, desc) {
    var c = arguments.length, r = c < 3 ? target : desc === null ? desc = Object.getOwnPropertyDescriptor(target, key) : desc, d;
    if (typeof Reflect === "object" && typeof Reflect.decorate === "function") r = Reflect.decorate(decorators, target, key, desc);
    else for (var i = decorators.length - 1; i >= 0; i--) if (d = decorators[i]) r = (c < 3 ? d(r) : c > 3 ? d(target, key, r) : d(target, key)) || r;
    return c > 3 && r && Object.defineProperty(target, key, r), r;
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.AppModule = void 0;
const common_1 = require("@nestjs/common");
const config_1 = require("@nestjs/config");
const throttler_1 = require("@nestjs/throttler");
const schedule_1 = require("@nestjs/schedule");
const database_module_1 = require("./database/database.module");
const auth_module_1 = require("./modules/auth/auth.module");
const users_module_1 = require("./modules/users/users.module");
const profiles_module_1 = require("./modules/profiles/profiles.module");
const goals_module_1 = require("./modules/goals/goals.module");
const devices_module_1 = require("./modules/devices/devices.module");
const health_module_1 = require("./modules/health/health.module");
const activity_module_1 = require("./modules/activity/activity.module");
const workouts_module_1 = require("./modules/workouts/workouts.module");
const hydration_module_1 = require("./modules/hydration/hydration.module");
const sleep_module_1 = require("./modules/sleep/sleep.module");
const nutrition_module_1 = require("./modules/nutrition/nutrition.module");
const weight_module_1 = require("./modules/weight/weight.module");
const insights_module_1 = require("./modules/insights/insights.module");
const reminders_module_1 = require("./modules/reminders/reminders.module");
const notifications_module_1 = require("./modules/notifications/notifications.module");
const ai_assistant_module_1 = require("./modules/ai-assistant/ai-assistant.module");
const challenges_module_1 = require("./modules/challenges/challenges.module");
const dashboard_module_1 = require("./modules/dashboard/dashboard.module");
let AppModule = class AppModule {
};
exports.AppModule = AppModule;
exports.AppModule = AppModule = __decorate([
    (0, common_1.Module)({
        imports: [
            config_1.ConfigModule.forRoot({ isGlobal: true, envFilePath: '.env' }),
            throttler_1.ThrottlerModule.forRootAsync({
                imports: [config_1.ConfigModule],
                useFactory: () => ({
                    throttlers: [{ ttl: 60000, limit: 120 }],
                }),
            }),
            schedule_1.ScheduleModule.forRoot(),
            database_module_1.DatabaseModule,
            auth_module_1.AuthModule,
            users_module_1.UsersModule,
            profiles_module_1.ProfilesModule,
            goals_module_1.GoalsModule,
            devices_module_1.DevicesModule,
            health_module_1.HealthModule,
            activity_module_1.ActivityModule,
            workouts_module_1.WorkoutsModule,
            hydration_module_1.HydrationModule,
            sleep_module_1.SleepModule,
            nutrition_module_1.NutritionModule,
            weight_module_1.WeightModule,
            insights_module_1.InsightsModule,
            reminders_module_1.RemindersModule,
            notifications_module_1.NotificationsModule,
            ai_assistant_module_1.AiAssistantModule,
            challenges_module_1.ChallengesModule,
            dashboard_module_1.DashboardModule,
        ],
    })
], AppModule);
//# sourceMappingURL=app.module.js.map