import { Body, Controller, Get, Post, UseGuards } from '@nestjs/common';
import { ApiTags, ApiBearerAuth, ApiOperation } from '@nestjs/swagger';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { WeightService } from './weight.service';

@ApiTags('weight')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('weight')
export class WeightController {
  constructor(private readonly weightService: WeightService) {}

  @Post()
  @ApiOperation({ summary: 'Log weight and body fat' })
  log(@CurrentUser() user: { id: string }, @Body() data: any) {
    return this.weightService.log(user.id, data);
  }

  @Get('history')
  @ApiOperation({ summary: 'Get weight trends' })
  getHistory(@CurrentUser() user: { id: string }) {
    return this.weightService.getHistory(user.id);
  }
}
