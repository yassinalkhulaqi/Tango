import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Post,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import { AuthUser } from '../../common/types';
import { ApiError } from '../../common/api-error';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { Public } from '../../common/decorators/public.decorator';
import { toPublicUser } from '../../common/mappers';
import { PrismaService } from '../../prisma/prisma.service';
import { AuthService } from './auth.service';
import {
  ForgotPasswordDto,
  LoginDto,
  LogoutDto,
  MfaChallengeDto,
  MfaCodeDto,
  MfaDisableDto,
  RefreshDto,
  RegisterDto,
  ResetPasswordDto,
} from './dto/auth.dto';

@ApiTags('auth')
@Controller('auth')
export class AuthController {
  constructor(
    private readonly auth: AuthService,
    private readonly prisma: PrismaService,
  ) {}

  @Public()
  @Throttle({ auth: { limit: 5, ttl: 60000 } })
  @Post('register')
  @ApiOperation({ summary: 'Create a new learner account' })
  async register(@Body() dto: RegisterDto) {
    return { data: await this.auth.register(dto) };
  }

  @Public()
  @Throttle({ auth: { limit: 5, ttl: 60000 } })
  @Post('login')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Authenticate with email and password' })
  async login(@Body() dto: LoginDto) {
    return { data: await this.auth.login(dto) };
  }

  @Public()
  @Throttle({ auth: { limit: 20, ttl: 60000 } })
  @Post('refresh')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Rotate an access/refresh token pair' })
  async refresh(@Body() dto: RefreshDto) {
    return { data: await this.auth.refresh(dto.refreshToken) };
  }

  @Post('logout')
  @HttpCode(HttpStatus.OK)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Revoke refresh token(s)' })
  async logout(@CurrentUser() user: AuthUser, @Body() dto: LogoutDto) {
    return { data: await this.auth.logout(user.id, dto.refreshToken) };
  }

  @Public()
  @Throttle({ auth: { limit: 3, ttl: 60000 } })
  @Post('forgot-password')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Request a single-use password reset token' })
  async forgotPassword(@Body() dto: ForgotPasswordDto) {
    return { data: await this.auth.forgotPassword(dto) };
  }

  @Public()
  @Throttle({ auth: { limit: 3, ttl: 60000 } })
  @Post('reset-password')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Set a new password with a single-use reset token' })
  async resetPassword(@Body() dto: ResetPasswordDto) {
    return { data: await this.auth.resetPassword(dto) };
  }

  @Public()
  @Throttle({ auth: { limit: 10, ttl: 60000 } })
  @Post('mfa/verify')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Complete an MFA login with an authenticator code' })
  async mfaVerify(@Body() dto: MfaChallengeDto) {
    return { data: await this.auth.mfaVerify(dto.challengeToken, dto.code) };
  }

  @Public()
  @Throttle({ auth: { limit: 10, ttl: 60000 } })
  @Post('mfa/recovery')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Complete an MFA login with a recovery code' })
  async mfaRecovery(@Body() dto: MfaChallengeDto) {
    return { data: await this.auth.mfaRecovery(dto.challengeToken, dto.code) };
  }

  @Post('mfa/setup')
  @HttpCode(HttpStatus.OK)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Start MFA enrollment and return a TOTP secret' })
  async mfaSetup(@CurrentUser() user: AuthUser) {
    return { data: await this.auth.mfaSetup(user.id) };
  }

  @Post('mfa/enable')
  @HttpCode(HttpStatus.OK)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Confirm MFA enrollment and receive recovery codes' })
  async mfaEnable(@CurrentUser() user: AuthUser, @Body() dto: MfaCodeDto) {
    return { data: await this.auth.mfaEnable(user.id, dto.code) };
  }

  @Post('mfa/disable')
  @HttpCode(HttpStatus.OK)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Disable MFA after confirming the password' })
  async mfaDisable(@CurrentUser() user: AuthUser, @Body() dto: MfaDisableDto) {
    return { data: await this.auth.mfaDisable(user.id, dto.password) };
  }

  @Get('me')
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Get the authenticated user' })
  async me(@CurrentUser() user: AuthUser) {
    const record = await this.prisma.user.findUnique({ where: { id: user.id } });
    if (!record) {
      throw new ApiError(HttpStatus.NOT_FOUND, 'USER_NOT_FOUND', 'User not found');
    }
    return { data: toPublicUser(record) };
  }
}
