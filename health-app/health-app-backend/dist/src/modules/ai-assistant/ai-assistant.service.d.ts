import { PrismaService } from '../../database/prisma.service';
export declare class AiAssistantService {
    private prisma;
    constructor(prisma: PrismaService);
    createConversation(userId: string, title?: string): Promise<{
        id: string;
        createdAt: Date;
        title: string | null;
        userId: string;
    }>;
    sendMessage(userId: string, conversationId: string, message: string): Promise<{
        response: string;
        message: {
            id: string;
            createdAt: Date;
            role: string;
            content: string;
            conversationId: string;
        };
    }>;
}
