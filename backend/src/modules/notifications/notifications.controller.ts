import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  Patch,
  Put,
  Query,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { AuthUser } from '../../common/types';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import {
  NotificationQueryDto,
  QuietHoursDto,
  UpdateNotificationPreferenceDto,
} from './dto/notifications.dto';
import { NotificationsService } from './notifications.service';

@ApiTags('notifications')
@ApiBearerAuth()
@Controller('notifications')
export class NotificationsController {
  constructor(private readonly notifications: NotificationsService) {}

  @Get()
  @ApiOperation({ summary: 'Paginated notifications' })
  async list(@CurrentUser() user: AuthUser, @Query() query: NotificationQueryDto) {
    return this.notifications.list(user.id, query);
  }

  @Get('unread-count')
  @ApiOperation({ summary: 'Number of unread notifications' })
  async unreadCount(@CurrentUser() user: AuthUser) {
    return { data: await this.notifications.unreadCount(user.id) };
  }

  @Patch('read-all')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Mark all notifications as read' })
  async markAll(@CurrentUser() user: AuthUser) {
    return { data: await this.notifications.markAllRead(user.id) };
  }

  @Get('preferences')
  @ApiOperation({ summary: 'Per-type delivery matrix and quiet hours' })
  async preferences(@CurrentUser() user: AuthUser) {
    return { data: await this.notifications.preferences(user.id) };
  }

  @Patch('preferences/:type')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Update one notification type' })
  async updatePreference(
    @CurrentUser() user: AuthUser,
    @Param('type') type: string,
    @Body() dto: UpdateNotificationPreferenceDto,
  ) {
    return {
      data: await this.notifications.updatePreference(user.id, type, dto),
    };
  }

  @Put('quiet-hours')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Configure or clear quiet hours' })
  async updateQuietHours(
    @CurrentUser() user: AuthUser,
    @Body() dto: QuietHoursDto,
  ) {
    return { data: await this.notifications.updateQuietHours(user.id, dto) };
  }

  @Patch(':id/read')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Mark one notification as read' })
  async markRead(@CurrentUser() user: AuthUser, @Param('id') id: string) {
    return { data: await this.notifications.markRead(user.id, id) };
  }
}
