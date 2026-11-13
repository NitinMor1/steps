import { Body, Controller, Param, Post, UseGuards } from '@nestjs/common';
import { ApiTags, ApiBearerAuth, ApiOperation } from '@nestjs/swagger';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { AiAssistantService } from './ai-assistant.service';

@ApiTags('ai')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('ai/conversations')
export class AiAssistantController {
  constructor(private readonly aiService: AiAssistantService) {}

  @Post()
  @ApiOperation({ summary: 'Create new AI conversation' })
  createConversation(@CurrentUser() user: { id: string }, @Body() body: { title?: string }) {
    return this.aiService.createConversation(user.id, body.title);
  }

  @Post(':id/messages')
  @ApiOperation({ summary: 'Send message to AI health companion' })
  sendMessage(
    @CurrentUser() user: { id: string },
    @Param('id') id: string,
    @Body() body: { message: string },
  ) {
    return this.aiService.sendMessage(user.id, id, body.message);
  }
}
