import { AiAssistantService } from './ai-assistant.service';
export declare class AiAssistantController {
    private readonly aiService;
    constructor(aiService: AiAssistantService);
    createConversation(user: {
        id: string;
    }, body: {
        title?: string;
    }): Promise<{
        id: string;
        createdAt: Date;
        title: string | null;
        userId: string;
    }>;
    sendMessage(user: {
        id: string;
    }, id: string, body: {
        message: string;
    }): Promise<{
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
