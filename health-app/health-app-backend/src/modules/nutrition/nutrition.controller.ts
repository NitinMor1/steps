import { Body, Controller, Get, Post, Query, UseGuards } from '@nestjs/common';
import { ApiTags, ApiBearerAuth, ApiOperation } from '@nestjs/swagger';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { NutritionService } from './nutrition.service';

@ApiTags('nutrition')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('nutrition')
export class NutritionController {
  constructor(private readonly nutritionService: NutritionService) {}

  @Get('food/search')
  @ApiOperation({ summary: 'Search Indian and international food database' })
  searchFood(@Query('q') q: string) {
    return this.nutritionService.searchFood(q);
  }

  @Post('meals')
  @ApiOperation({ summary: 'Log a meal with food items' })
  logMeal(@CurrentUser() user: { id: string }, @Body() data: any) {
    return this.nutritionService.logMeal(user.id, data);
  }

  @Get('meals/today')
  @ApiOperation({ summary: 'Get today meals and macro breakdown' })
  getToday(@CurrentUser() user: { id: string }) {
    return this.nutritionService.getToday(user.id);
  }
}
