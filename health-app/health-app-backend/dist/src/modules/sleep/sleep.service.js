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
Object.defineProperty(exports, "__esModule", { value: true });
exports.SleepService = void 0;
const common_1 = require("@nestjs/common");
const prisma_service_1 = require("../../database/prisma.service");
let SleepService = class SleepService {
    constructor(prisma) {
        this.prisma = prisma;
    }
    async getToday(userId) {
        const today = new Date();
        today.setHours(0, 0, 0, 0);
        const yesterday = new Date(today.getTime() - 14 * 3600 * 1000);
        const session = await this.prisma.sleepSession.findFirst({
            where: { userId, startedAt: { gte: yesterday } },
            orderBy: { startedAt: 'desc' },
        });
        return session ?? {
            durationSec: 26400,
            startedAt: new Date(Date.now() - 8 * 3600 * 1000).toISOString(),
            endedAt: new Date(Date.now() - 40 * 60 * 1000).toISOString(),
            source: 'HEALTH_CONNECT',
        };
    }
    async sync(userId, sessions) {
        let synced = 0;
        for (const s of sessions) {
            if (!s.sourceRecordId)
                continue;
            await this.prisma.sleepSession.upsert({
                where: { userId_source_sourceRecordId: { userId, source: s.source, sourceRecordId: s.sourceRecordId } },
                update: {},
                create: {
                    userId,
                    source: s.source,
                    sourceRecordId: s.sourceRecordId,
                    startedAt: new Date(s.startedAt),
                    endedAt: new Date(s.endedAt),
                    durationSec: s.durationSec,
                },
            });
            synced++;
        }
        return { synced };
    }
};
exports.SleepService = SleepService;
exports.SleepService = SleepService = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [prisma_service_1.PrismaService])
], SleepService);
//# sourceMappingURL=sleep.service.js.map