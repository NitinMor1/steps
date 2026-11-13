import { Controller, Get, Query, UseGuards } from '@nestjs/common';
import { ApiTags, ApiBearerAuth, ApiOperation, ApiQuery } from '@nestjs/swagger';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { DashboardService } from './dashboard.service';

@ApiTags('dashboard')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('dashboard')
export class DashboardController {
  constructor(private readonly dashboardService: DashboardService) {}

  @Get('today')
  @ApiOperation({ summary: 'Get unified today dashboard data' })
  @ApiQuery({ name: 'date', required: false, example: '2026-11-02' })
  getToday(@CurrentUser() user: { id: string }, @Query('date') date?: string) {
    return this.dashboardService.getToday(user.id, date);
  }

  @Get('wellness-score')
  @ApiOperation({ summary: 'Get daily wellness score (out of 100)' })
  getWellnessScore(@CurrentUser() user: { id: string }) {
    return this.dashboardService.getWellnessScore(user.id);
  }
}
