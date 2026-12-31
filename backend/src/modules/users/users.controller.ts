import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  Patch,
  Post,
  Query,
  UploadedFile,
  UseInterceptors,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { Throttle } from '@nestjs/throttler';
import { Role } from '@prisma/client';
import {
  ApiBearerAuth,
  ApiBody,
  ApiConsumes,
  ApiOperation,
  ApiTags,
} from '@nestjs/swagger';
import { Roles } from '../../common/decorators/roles.decorator';
import { AuthUser } from '../../common/types';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import {
  DeleteAccountDto,
  SearchUsersDto,
  UpdateProfileDto,
  UpdateSettingsDto,
} from './dto/users.dto';
import { UsersService } from './users.service';

@ApiTags('users')
@ApiBearerAuth()
@Controller('users')
export class UsersController {
  constructor(private readonly users: UsersService) {}

  @Get('me')
  @ApiOperation({ summary: 'Get current user profile' })
  async me(@CurrentUser() user: AuthUser) {
    return { data: await this.users.me(user.id) };
  }

  @Patch('me')
  @ApiOperation({ summary: 'Update display name, avatar, bio or locale' })
  async updateProfile(@CurrentUser() user: AuthUser, @Body() dto: UpdateProfileDto) {
    return { data: await this.users.updateProfile(user.id, dto) };
  }

  @Post('me/avatar')
  @HttpCode(HttpStatus.OK)
  // Uploads are expensive (multipart + image sniffing); cap per account/IP.
  @Throttle({ default: { limit: 6, ttl: 60_000 } })
  @UseInterceptors(
    // Multer's default storage keeps the file in memory; the size limit is
    // enforced here and re-checked in the service.
    FileInterceptor('file', {
      limits: { fileSize: UsersService.maxAvatarBytes, files: 1 },
    }),
  )
  @ApiConsumes('multipart/form-data')
  @ApiBody({
    schema: {
      type: 'object',
      properties: { file: { type: 'string', format: 'binary' } },
    },
  })
  @ApiOperation({ summary: 'Upload a profile avatar (PNG, JPEG or WebP, 2 MB max)' })
  async uploadAvatar(
    @CurrentUser() user: AuthUser,
    @UploadedFile() file?: { buffer?: Buffer; mimetype?: string; size?: number },
  ) {
    return { data: await this.users.updateAvatar(user.id, file) };
  }

  @Get('me/export')
  @ApiOperation({ summary: 'Export all personal data as JSON' })
  async exportData(@CurrentUser() user: AuthUser) {
    return { data: await this.users.exportData(user.id) };
  }

  @Delete('me')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Permanently delete the account and its data' })
  async deleteAccount(
    @CurrentUser() user: AuthUser,
    @Body() dto: DeleteAccountDto,
  ) {
    return { data: await this.users.deleteAccount(user.id, dto) };
  }

  @Get('settings')
  @ApiOperation({ summary: 'Get user settings' })
  async settings(@CurrentUser() user: AuthUser) {
    return { data: await this.users.getSettings(user.id) };
  }

  @Patch('settings')
  @ApiOperation({ summary: 'Update user settings' })
  async updateSettings(@CurrentUser() user: AuthUser, @Body() dto: UpdateSettingsDto) {
    return { data: await this.users.updateSettings(user.id, dto) };
  }

  @Get('search')
  @ApiOperation({ summary: 'Search users' })
  async search(@Query() query: SearchUsersDto) {
    return this.users.search(query);
  }

  @Get('admin/overview')
  @Roles(Role.ADMIN)
  @ApiOperation({ summary: 'Admin-only platform overview' })
  async adminOverview() {
    return { data: await this.users.adminOverview() };
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get a public user profile' })
  async profile(@Param('id') id: string) {
    return { data: await this.users.publicProfile(id) };
  }
}
