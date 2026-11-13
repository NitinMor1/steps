import { Body, Controller, Get, Post, UseGuards } from '@nestjs/common';
import { ApiTags, ApiBearerAuth, ApiOperation } from '@nestjs/swagger';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { SleepService } from './sleep.service';

@ApiTags('sleep')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('sleep')
export class SleepController {
  constructor(private readonly sleepService: SleepService) {}

  @Get('today')
  @ApiOperation({ summary: 'Get last night sleep record' })
  getToday(@CurrentUser() user: { id: string }) {
    return this.sleepService.getToday(user.id);
  }

  @Post('sync')
  @ApiOperation({ summary: 'Sync sleep sessions from Health Connect / HealthKit' })
  sync(@CurrentUser() user: { id: string }, @Body() body: { sessions: any[] }) {
    return this.sleepService.sync(user.id, body.sessions);
  }
}
