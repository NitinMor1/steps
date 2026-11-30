import { Body, Controller, Get, Post, UseGuards } from '@nestjs/common';
import { ApiTags, ApiBearerAuth, ApiOperation } from '@nestjs/swagger';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { GamificationService } from './gamification.service';

@ApiTags('gamification')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('gamification')
export class GamificationController {
  constructor(private readonly gamificationService: GamificationService) {}

  @Get('stats')
  @ApiOperation({ summary: 'Get user XP, level, coins, streak, and avatar' })
  getUserStats(@CurrentUser() user: { id: string }) {
    return this.gamificationService.getUserStats(user.id);
  }

  @Get('quests')
  @ApiOperation({ summary: 'Get daily mini-quests' })
  getDailyQuests(@CurrentUser() user: { id: string }) {
    return this.gamificationService.getDailyQuests(user.id);
  }

  @Get('badges')
  @ApiOperation({ summary: 'Get achievements and badge collection' })
  getBadges(@CurrentUser() user: { id: string }) {
    return this.gamificationService.getBadges(user.id);
  }

  @Get('journey')
  @ApiOperation({ summary: 'Get virtual walking journey progress' })
  getVirtualJourney(@CurrentUser() user: { id: string }) {
    return this.gamificationService.getVirtualJourney(user.id);
  }

  @Post('avatar')
  @ApiOperation({ summary: 'Update avatar custom appearance' })
  updateAvatar(@CurrentUser() user: { id: string }, @Body() body: any) {
    return this.gamificationService.updateAvatar(user.id, body);
  }
}
