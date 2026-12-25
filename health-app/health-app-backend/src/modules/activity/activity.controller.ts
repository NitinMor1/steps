import { Body, Controller, Get, Post, Query, UseGuards } from '@nestjs/common';
import { ApiTags, ApiBearerAuth, ApiOperation } from '@nestjs/swagger';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { ActivityService } from './activity.service';

@ApiTags('activity')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('activity')
export class ActivityController {
  constructor(private readonly activityService: ActivityService) {}

  @Get('today')
  @ApiOperation({ summary: 'Get today activity details' })
  getToday(@CurrentUser() user: { id: string }, @Query('date') date?: string) {
    return this.activityService.getToday(user.id, date);
  }

  @Get('history')
  @ApiOperation({ summary: 'Get daily activity history' })
  getHistory(
    @CurrentUser() user: { id: string },
    @Query('from') from?: string,
    @Query('to') to?: string,
  ) {
    return this.activityService.getHistory(user.id, from, to);
  }

  @Post('sync')
  @ApiOperation({ summary: 'Sync sensor / health platform activity summary' })
  sync(@CurrentUser() user: { id: string }, @Body() data: any) {
    return this.activityService.syncSummary(user.id, data);
  }

  @Get('meal-checkins')
  @ApiOperation({ summary: 'Get daily meal check-ins for a date range' })
  getMealCheckins(
    @CurrentUser() user: { id: string },
    @Query('from') from?: string,
    @Query('to') to?: string,
  ) {
    return this.activityService.getMealCheckins(user.id, from, to);
  }

  @Post('meal-checkin')
  @ApiOperation({ summary: 'Upsert a 1-tap meal check-in' })
  upsertMealCheckin(@CurrentUser() user: { id: string }, @Body() data: any) {
    return this.activityService.upsertMealCheckin(user.id, data);
  }
}
