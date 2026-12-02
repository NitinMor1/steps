import { Body, Controller, Get, Patch, Post, UseGuards } from '@nestjs/common';
import { ApiTags, ApiBearerAuth } from '@nestjs/swagger';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { ProfilesService } from './profiles.service';

@ApiTags('users')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('users/me')
export class ProfilesController {
  constructor(private readonly profilesService: ProfilesService) {}

  @Get('profile')
  getProfile(@CurrentUser() user: { id: string }) {
    return this.profilesService.getProfile(user.id);
  }

  @Patch('profile')
  updateProfile(@CurrentUser() user: { id: string }, @Body() data: any) {
    return this.profilesService.updateProfile(user.id, data);
  }

  @Get('weights')
  getWeightRecords(@CurrentUser() user: { id: string }) {
    return this.profilesService.getWeightRecords(user.id);
  }

  @Post('weights')
  addWeightRecord(@CurrentUser() user: { id: string }, @Body() data: any) {
    return this.profilesService.addWeightRecord(user.id, data);
  }

  @Get('preferences')
  getPreferences(@CurrentUser() user: { id: string }) {
    return this.profilesService.getPreferences(user.id);
  }

  @Patch('preferences')
  updatePreferences(@CurrentUser() user: { id: string }, @Body() data: any) {
    return this.profilesService.updatePreferences(user.id, data);
  }
}
