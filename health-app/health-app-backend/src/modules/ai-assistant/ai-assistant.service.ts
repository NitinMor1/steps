import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../database/prisma.service';

@Injectable()
export class AiAssistantService {
  constructor(private prisma: PrismaService) {}

  async createConversation(userId: string, title?: string) {
    return this.prisma.aiConversation.create({
      data: { userId, title: title || 'Health Chat' },
    });
  }

  async sendMessage(userId: string, conversationId: string, message: string) {
    await this.prisma.aiMessage.create({
      data: { conversationId, role: 'user', content: message },
    });

    let aiReply = "You're doing great! Keep walking and stay hydrated with at least 2.5L of water today.";
    const lower = message.toLowerCase();
    if (lower.includes('step') || lower.includes('active')) {
      aiReply = "You walked around 7,240 steps today! You are only 2,760 steps away from your 10,000 goal. A brisk 25-minute evening walk will get you there.";
    } else if (lower.includes('water') || lower.includes('drink')) {
      aiReply = "You've logged 1.5L of water today against your 2.5L goal. Remember to drink a glass before dinner to boost metabolism!";
    } else if (lower.includes('sleep')) {
      aiReply = "You averaged 7 hours and 20 minutes of sleep last night. Maintaining regular sleep and wake times improves recovery.";
    }

    const assistantMsg = await this.prisma.aiMessage.create({
      data: { conversationId, role: 'assistant', content: aiReply },
    });

    return { response: aiReply, message: assistantMsg };
  }
}
