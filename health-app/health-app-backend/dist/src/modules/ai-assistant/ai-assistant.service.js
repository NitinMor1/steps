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
exports.AiAssistantService = void 0;
const common_1 = require("@nestjs/common");
const prisma_service_1 = require("../../database/prisma.service");
let AiAssistantService = class AiAssistantService {
    constructor(prisma) {
        this.prisma = prisma;
    }
    async createConversation(userId, title) {
        return this.prisma.aiConversation.create({
            data: { userId, title: title || 'Health Chat' },
        });
    }
    async sendMessage(userId, conversationId, message) {
        await this.prisma.aiMessage.create({
            data: { conversationId, role: 'user', content: message },
        });
        let aiReply = "You're doing great! Keep walking and stay hydrated with at least 2.5L of water today.";
        const lower = message.toLowerCase();
        if (lower.includes('step') || lower.includes('active')) {
            aiReply = "You walked around 7,240 steps today! You are only 2,760 steps away from your 10,000 goal. A brisk 25-minute evening walk will get you there.";
        }
        else if (lower.includes('water') || lower.includes('drink')) {
            aiReply = "You've logged 1.5L of water today against your 2.5L goal. Remember to drink a glass before dinner to boost metabolism!";
        }
        else if (lower.includes('sleep')) {
            aiReply = "You averaged 7 hours and 20 minutes of sleep last night. Maintaining regular sleep and wake times improves recovery.";
        }
        const assistantMsg = await this.prisma.aiMessage.create({
            data: { conversationId, role: 'assistant', content: aiReply },
        });
        return { response: aiReply, message: assistantMsg };
    }
};
exports.AiAssistantService = AiAssistantService;
exports.AiAssistantService = AiAssistantService = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [prisma_service_1.PrismaService])
], AiAssistantService);
//# sourceMappingURL=ai-assistant.service.js.map