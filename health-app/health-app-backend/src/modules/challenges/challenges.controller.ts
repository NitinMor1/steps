import { Controller, Get, Param, Post, UseGuards } from '@nestjs/common';
import { ApiTags, ApiBearerAuth, ApiOperation } from '@nestjs/swagger';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { ChallengesService } from './challenges.service';

@ApiTags('challenges')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('challenges')
export class ChallengesController {
  constructor(private readonly challengesService: ChallengesService) {}

  @Get()
  @ApiOperation({ summary: 'Get active community, streak, and team challenges' })
  getActiveChallenges(@CurrentUser() user: { id: string }) {
    return this.challengesService.getActiveChallenges(user.id);
  }

  @Post(':id/join')
  @ApiOperation({ summary: 'Join a challenge' })
  joinChallenge(@CurrentUser() user: { id: string }, @Param('id') id: string) {
    return this.challengesService.joinChallenge(user.id, id);
  }
}
