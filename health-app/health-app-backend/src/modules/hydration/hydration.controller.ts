import { Body, Controller, Delete, Get, Param, Post, UseGuards } from '@nestjs/common';
import { ApiTags, ApiBearerAuth, ApiOperation } from '@nestjs/swagger';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { HydrationService } from './hydration.service';

@ApiTags('hydration')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('water')
export class HydrationController {
  constructor(private readonly hydrationService: HydrationService) {}

  @Post()
  @ApiOperation({ summary: 'One-tap log water intake' })
  addWater(@CurrentUser() user: { id: string }, @Body() body: { amountMl: number; loggedAt?: string }) {
    return this.hydrationService.addWater(user.id, body.amountMl, body.loggedAt);
  }

  @Get('today')
  @ApiOperation({ summary: 'Get water consumption for today' })
  getToday(@CurrentUser() user: { id: string }) {
    return this.hydrationService.getToday(user.id);
  }

  @Delete(':id')
  @ApiOperation({ summary: 'Delete a water log' })
  deleteLog(@CurrentUser() user: { id: string }, @Param('id') id: string) {
    return this.hydrationService.deleteLog(user.id, id);
  }
}
