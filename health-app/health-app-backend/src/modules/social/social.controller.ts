import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import {
  LeaderboardPeriod,
  LeaderboardScope,
  SocialService,
} from './social.service';

@ApiTags('social')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('social')
export class SocialController {
  constructor(private readonly socialService: SocialService) {}

  // ─── Friends ────────────────────────────────────────────────────────────────
  @Get('friends')
  @ApiOperation({ summary: 'Get accepted friends with today & weekly step progress' })
  getFriends(@CurrentUser() user: { id: string }) {
    return this.socialService.getFriends(user.id);
  }

  @Get('friends/requests')
  @ApiOperation({ summary: 'Get incoming and outgoing friend requests' })
  getFriendRequests(@CurrentUser() user: { id: string }) {
    return this.socialService.getFriendRequests(user.id);
  }

  @Get('friends/search')
  @ApiOperation({ summary: 'Search app users to add as friends' })
  searchUsers(
    @CurrentUser() user: { id: string },
    @Query('q') q?: string,
  ) {
    return this.socialService.searchUsers(user.id, q ?? '');
  }

  @Post('friends/request')
  @ApiOperation({ summary: 'Send a friend request' })
  sendFriendRequest(
    @CurrentUser() user: { id: string },
    @Body() body: { friendId: string },
  ) {
    return this.socialService.sendFriendRequest(user.id, body.friendId);
  }

  @Post('friends/respond')
  @ApiOperation({ summary: 'Accept or decline a friend request' })
  respondFriendRequest(
    @CurrentUser() user: { id: string },
    @Body() body: { requestId: string; action: 'ACCEPT' | 'DECLINE' },
  ) {
    return this.socialService.respondFriendRequest(
      user.id,
      body.requestId,
      body.action,
    );
  }

  @Delete('friends/:friendId')
  @ApiOperation({ summary: 'Remove a friend' })
  removeFriend(
    @CurrentUser() user: { id: string },
    @Param('friendId') friendId: string,
  ) {
    return this.socialService.removeFriend(user.id, friendId);
  }

  @Post('react')
  @ApiOperation({ summary: 'Send a high-five or cheer to a friend' })
  sendReaction(
    @CurrentUser() user: { id: string },
    @Body() body: { activityId?: string; receiverId: string; reaction: string },
  ) {
    return this.socialService.sendReaction(
      user.id,
      body.activityId,
      body.receiverId,
      body.reaction,
    );
  }

  // ─── Groups ─────────────────────────────────────────────────────────────────
  @Get('groups')
  @ApiOperation({ summary: 'Get groups user belongs to' })
  getGroups(@CurrentUser() user: { id: string }) {
    return this.socialService.getUserGroups(user.id);
  }

  @Get('groups/:id/members')
  @ApiOperation({ summary: 'Get members and live step progress in a group' })
  getGroupMembers(
    @CurrentUser() user: { id: string },
    @Param('id') id: string,
  ) {
    return this.socialService.getGroupMembers(user.id, id);
  }

  @Get('groups/:id/leaderboard')
  @ApiOperation({ summary: 'Get live group leaderboard' })
  getGroupLeaderboard(
    @CurrentUser() user: { id: string },
    @Param('id') id: string,
  ) {
    return this.socialService.getGroupLeaderboard(user.id, id);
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

  @Post('groups/:id/add-friend')
  @ApiOperation({ summary: 'Add a friend to a group' })
  addFriendToGroup(
    @CurrentUser() user: { id: string },
    @Param('id') id: string,
    @Body() body: { friendId: string },
  ) {
    return this.socialService.addFriendToGroup(user.id, id, body.friendId);
  }

  @Post('groups/:id/leave')
  @ApiOperation({ summary: 'Leave a community group' })
  leaveGroup(@CurrentUser() user: { id: string }, @Param('id') id: string) {
    return this.socialService.leaveGroup(user.id, id);
  }

  // ─── Dynamic Leaderboard ────────────────────────────────────────────────────
  @Get('leaderboard')
  @ApiOperation({ summary: 'Get dynamic global, group, or friends leaderboard' })
  getLeaderboard(
    @CurrentUser() user: { id: string },
    @Query('scope') scope?: LeaderboardScope,
    @Query('period') period?: LeaderboardPeriod,
    @Query('groupId') groupId?: string,
  ) {
    return this.socialService.getLeaderboard(user.id, {
      scope,
      period,
      groupId,
    });
  }

  // ─── Step Battles & Games ───────────────────────────────────────────────────
  @Get('battles/active')
  @ApiOperation({ summary: 'Get active step race and group battle' })
  getActiveBattle(
    @CurrentUser() user: { id: string },
    @Query('groupId') groupId?: string,
  ) {
    return this.socialService.getActiveBattle(user.id, groupId);
  }

  @Post('battles/challenge')
  @ApiOperation({ summary: 'Start a 7-day group vs group step battle' })
  startBattle(
    @CurrentUser() user: { id: string },
    @Body() body: { myGroupId: string; durationDays?: number },
  ) {
    return this.socialService.startGroupBattle(
      user.id,
      body.myGroupId,
      body.durationDays ?? 7,
    );
  }
}
