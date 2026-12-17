import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  Post,
  Query,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { Role } from '@prisma/client';
import { AuthUser } from '../../common/types';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { Roles } from '../../common/decorators/roles.decorator';
import { AdminService } from './admin.service';
import { ListAdminUsersDto, SuspendUserDto } from './dto/admin.dto';

@ApiTags('admin')
@ApiBearerAuth()
@Roles(Role.ADMIN)
@Controller('admin')
export class AdminController {
  constructor(private readonly admin: AdminService) {}

  @Get('users')
  @ApiOperation({ summary: 'List accounts with suspension state' })
  async users(@Query() query: ListAdminUsersDto) {
    return this.admin.users(query);
  }

  @Post('users/:id/suspend')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Suspend an account and revoke its sessions' })
  async suspend(
    @CurrentUser() actor: AuthUser,
    @Param('id') id: string,
    @Body() dto: SuspendUserDto,
  ) {
    return { data: await this.admin.suspend(actor.id, id, dto) };
  }

  @Post('users/:id/unsuspend')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Lift a suspension' })
  async unsuspend(@CurrentUser() actor: AuthUser, @Param('id') id: string) {
    return { data: await this.admin.unsuspend(actor.id, id) };
  }
}
