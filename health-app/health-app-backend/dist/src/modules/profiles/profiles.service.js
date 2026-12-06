"use strict";
var __decorate = (this && this.__decorate) || function (decorators, target, key, desc) {
    var c = arguments.length, r = c < 3 ? target : desc === null ? desc = Object.getOwnPropertyDescriptor(target, key) : desc, d;
    if (typeof Reflect === "object" && typeof Reflect.decorate === "function") r = Reflect.decorate(decorators, target, key, desc);
    else for (var i = decorators.length - 1; i >= 0; i--) if (d = decorators[i]) r = (c < 3 ? d(r) : c > 3 ? d(target, key, r) : d(target, key)) || r;
    return c > 3 && r && Object.defineProperty(target, key, r), r;
};
var __metadata = (this && this.__metadata) || function (k, v) {
    if (typeof Reflect === "object" && typeof Reflect.metadata === "function") return Reflect.metadata(k, v);
};
var ProfilesService_1;
Object.defineProperty(exports, "__esModule", { value: true });
exports.ProfilesService = void 0;
const common_1 = require("@nestjs/common");
const prisma_service_1 = require("../../database/prisma.service");
let ProfilesService = ProfilesService_1 = class ProfilesService {
    constructor(prisma) {
        this.prisma = prisma;
        this.logger = new common_1.Logger(ProfilesService_1.name);
    }
    async getProfile(userId) {
        return this.prisma.userProfile.findUnique({ where: { userId } });
    }
    async updateProfile(userId, data) {
        this.logger.log(`Updating profile for user ${userId}`);
        const formattedData = {};
        if (data.name !== undefined) {
            formattedData.name = String(data.name).trim();
            if (!formattedData.name || formattedData.name.length > 70)
                throw new common_1.BadRequestException('name must contain 1 to 70 characters');
        }
        if (data.gender !== undefined) {
            formattedData.gender = String(data.gender).toUpperCase();
            if (!['MALE', 'FEMALE', 'OTHER'].includes(formattedData.gender))
                throw new common_1.BadRequestException('gender must be MALE, FEMALE, or OTHER');
        }
        const ranges = {
            heightCm: [80, 250],
            currentWeightKg: [20, 500],
            targetWeightKg: [20, 500],
            waistCm: [30, 250],
            bodyFatPercent: [2, 75],
        };
        for (const field of Object.keys(ranges)) {
            if (data[field] !== undefined) {
                const value = data[field] === null ? null : Number(data[field]);
                const [min, max] = ranges[field];
                if (value !== null && (!Number.isFinite(value) || value < min || value > max)) {
                    throw new common_1.BadRequestException(`${field} must be between ${min} and ${max}`);
                }
                formattedData[field] = value;
            }
        }
        if (data.activityLevel !== undefined) {
            formattedData.activityLevel = String(data.activityLevel).toUpperCase();
            if (!['SEDENTARY', 'LIGHTLY_ACTIVE', 'MODERATELY_ACTIVE', 'VERY_ACTIVE'].includes(formattedData.activityLevel)) {
                throw new common_1.BadRequestException('activityLevel is invalid');
            }
        }
        if (data.avatarUrl !== undefined)
            formattedData.avatarUrl = String(data.avatarUrl);
        if (data.title !== undefined)
            formattedData.title = String(data.title);
        if (data.profileFrame !== undefined)
            formattedData.profileFrame = String(data.profileFrame);
        if (data.dob !== undefined && data.dob !== null) {
            const parsed = new Date(data.dob);
            if (isNaN(parsed.getTime()) || parsed.getTime() > Date.now())
                throw new common_1.BadRequestException('dob must be a valid past date');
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
        }
        catch (error) {
            this.logger.error(`❌ Error updating profile for user ${userId}: ${error.message}`, error.stack);
            throw error;
        }
    }
    async getWeightRecords(userId) {
        return this.prisma.weightRecord.findMany({
            where: { userId },
            orderBy: { recordedAt: 'desc' },
            take: 500,
        });
    }
    async addWeightRecord(userId, data) {
        const weightKg = Number(data.weightKg);
        if (!Number.isFinite(weightKg) || weightKg < 20 || weightKg > 500) {
            throw new common_1.BadRequestException('weightKg must be between 20 and 500');
        }
        const recordedAt = data.recordedAt ? new Date(data.recordedAt) : new Date();
        if (Number.isNaN(recordedAt.getTime()) || recordedAt.getTime() > Date.now())
            throw new common_1.BadRequestException('recordedAt must be a valid date not in the future');
        const bodyFatPercent = data.bodyFatPercent == null ? null : Number(data.bodyFatPercent);
        if (bodyFatPercent !== null && (!Number.isFinite(bodyFatPercent) || bodyFatPercent < 2 || bodyFatPercent > 75)) {
            throw new common_1.BadRequestException('bodyFatPercent must be between 2 and 75');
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
    async getPreferences(userId) {
        return this.prisma.userPreference.findUnique({ where: { userId } });
    }
    async updatePreferences(userId, data) {
        return this.prisma.userPreference.upsert({
            where: { userId },
            update: data,
            create: { userId, ...data },
        });
    }
};
exports.ProfilesService = ProfilesService;
exports.ProfilesService = ProfilesService = ProfilesService_1 = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [prisma_service_1.PrismaService])
], ProfilesService);
//# sourceMappingURL=profiles.service.js.map