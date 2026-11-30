import { Body, Controller, Get, Param, Post, UseGuards } from '@nestjs/common';
import { ApiTags, ApiBearerAuth, ApiOperation } from '@nestjs/swagger';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { SocialService } from './social.service';

@ApiTags('social')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('social')
export class SocialController {
  constructor(private readonly socialService: SocialService) {}

  @Get('friends')
  @ApiOperation({ summary: 'Get friends list with today activity and live rankings' })
  getFriends(@CurrentUser() user: { id: string }) {
    return this.socialService.getFriends(user.id);
  }

  @Post('react')
  @ApiOperation({ summary: 'Send a high-five or cheer to a friend' })
  sendReaction(
    @CurrentUser() user: { id: string },
    @Body() body: { activityId: string; receiverId: string; reaction: string },
  ) {
    return this.socialService.sendReaction(user.id, body.activityId, body.receiverId, body.reaction);
  }

  @Get('groups')
  @ApiOperation({ summary: 'Get groups user belongs to' })
  getGroups(@CurrentUser() user: { id: string }) {
    return this.socialService.getUserGroups(user.id);
  }

  @Get('groups/:id/leaderboard')
  @ApiOperation({ summary: 'Get live group leaderboard' })
  getGroupLeaderboard(@Param('id') id: string) {
    return this.socialService.getGroupLeaderboard(id);
  }

  @Post('groups')
  @ApiOperation({ summary: 'Create private or public community group' })
  createGroup(
    @CurrentUser() user: { id: string },
    @Body() body: { name: string; description?: string; isPrivate?: boolean },
  ) {
    return this.socialService.createGroup(user.id, body);
  }

  @Post('groups/join')
  @ApiOperation({ summary: 'Join community group via invite code' })
  joinGroup(
    @CurrentUser() user: { id: string },
    @Body() body: { inviteCode: string },
  ) {
    return this.socialService.joinGroupByCode(user.id, body.inviteCode);
  }

  @Get('battles/active')
  @ApiOperation({ summary: 'Get active weekly group battle' })
  getActiveBattle(@CurrentUser() user: { id: string }) {
    return this.socialService.getActiveBattle(user.id);
  }
}
