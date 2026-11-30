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
        this.logger.log(`Updating profile for user ${userId}: ${JSON.stringify(data)}`);
        const formattedData = {};
        if (data.name !== undefined)
            formattedData.name = String(data.name);
        if (data.gender !== undefined)
            formattedData.gender = String(data.gender);
        if (data.heightCm !== undefined && data.heightCm !== null) {
            formattedData.heightCm = Number(data.heightCm);
        }
        if (data.avatarUrl !== undefined)
            formattedData.avatarUrl = String(data.avatarUrl);
        if (data.title !== undefined)
            formattedData.title = String(data.title);
        if (data.profileFrame !== undefined)
            formattedData.profileFrame = String(data.profileFrame);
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
        }
        catch (error) {
            this.logger.error(`❌ Error updating profile for user ${userId}: ${error.message}`, error.stack);
            throw error;
        }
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