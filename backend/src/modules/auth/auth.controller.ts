import {
  Body,
  Controller,
  Delete,
  Get,
  Headers,
  HttpCode,
  HttpStatus,
  Param,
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
import { MfaService } from './mfa.service';
import {
  ChangePasswordDto,
  ForgotPasswordDto,
  LoginDto,
  LogoutDto,
  MfaChallengeDto,
  MfaCodeDto,
  RefreshDto,
  RegisterDto,
  ResetPasswordDto,
  StepUpDto,
  VerifyEmailDto,
} from './dto/auth.dto';

@ApiTags('auth')
@Controller('auth')
export class AuthController {
  constructor(
    private readonly auth: AuthService,
    private readonly mfa: MfaService,
    private readonly prisma: PrismaService,
  ) {}

  @Public()
  @Throttle({ auth: { limit: 5, ttl: 60000 } })
  @Post('register')
  @ApiOperation({ summary: 'Create a new learner account' })
  async register(
    @Body() dto: RegisterDto,
    @Headers('user-agent') userAgent?: string,
  ) {
    return { data: await this.auth.register(dto, userAgent) };
  }

  @Public()
  @Throttle({ auth: { limit: 5, ttl: 60000 } })
  @Post('login')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Authenticate with email and password (may return an MFA challenge)',
  })
  async login(@Body() dto: LoginDto, @Headers('user-agent') userAgent?: string) {
    return { data: await this.auth.login(dto, userAgent) };
  }

  @Public()
  @Throttle({ auth: { limit: 10, ttl: 60000 } })
  @Post('mfa/challenge')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Complete an MFA challenge with a TOTP or recovery code' })
  async mfaChallenge(
    @Body() dto: MfaChallengeDto,
    @Headers('user-agent') userAgent?: string,
  ) {
    return {
      data: await this.auth.completeMfaChallenge(dto.mfaToken, dto.code, userAgent),
    };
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
    return {
      data: await this.auth.logout(user.id, dto.refreshToken, user.sessionId),
    };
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

  @Get('mfa')
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Two-factor status for the current user' })
  async mfaStatus(@CurrentUser() user: AuthUser) {
    return { data: await this.mfa.status(user.id) };
  }

  @Post('mfa/enroll')
  @ApiBearerAuth()
  @HttpCode(HttpStatus.OK)
  @Throttle({ auth: { limit: 5, ttl: 60000 } })
  @ApiOperation({ summary: 'Start TOTP enrollment and return the secret once' })
  async mfaEnroll(@CurrentUser() user: AuthUser) {
    return { data: await this.mfa.enroll(user.id) };
  }

  @Post('mfa/confirm')
  @ApiBearerAuth()
  @HttpCode(HttpStatus.OK)
  @Throttle({ auth: { limit: 10, ttl: 60000 } })
  @ApiOperation({ summary: 'Confirm TOTP enrollment and return recovery codes once' })
  async mfaConfirm(@CurrentUser() user: AuthUser, @Body() dto: MfaCodeDto) {
    return { data: await this.mfa.confirm(user.id, dto.code) };
  }

  @Post('mfa/disable')
  @ApiBearerAuth()
  @HttpCode(HttpStatus.OK)
  @Throttle({ auth: { limit: 5, ttl: 60000 } })
  @ApiOperation({ summary: 'Disable two-factor authentication (requires a valid code)' })
  async mfaDisable(@CurrentUser() user: AuthUser, @Body() dto: MfaCodeDto) {
    await this.mfa.disable(user.id, dto.code);
    return { data: { disabled: true } };
  }

  @Post('mfa/verify')
  @ApiBearerAuth()
  @HttpCode(HttpStatus.OK)
  @Throttle({ auth: { limit: 10, ttl: 60000 } })
  @ApiOperation({ summary: 'Verify a TOTP or recovery code for step-up' })
  async mfaVerify(@CurrentUser() user: AuthUser, @Body() dto: MfaCodeDto) {
    const factor = await this.mfa.verify(user.id, dto.code);
    return { data: { verified: true, factor } };
  }

  @Post('mfa/recovery-codes')
  @ApiBearerAuth()
  @HttpCode(HttpStatus.OK)
  @Throttle({ auth: { limit: 5, ttl: 60000 } })
  @ApiOperation({ summary: 'Rotate recovery codes (requires a valid code)' })
  async mfaRegenerateRecoveryCodes(
    @CurrentUser() user: AuthUser,
    @Body() dto: MfaCodeDto,
  ) {
    return { data: await this.mfa.regenerateRecoveryCodes(user.id, dto.code) };
  }

  @Get('sessions')
  @ApiBearerAuth()
  @ApiOperation({ summary: 'List active sessions for the current user' })
  async sessions(@CurrentUser() user: AuthUser) {
    return { data: await this.auth.listSessions(user.id, user.sessionId) };
  }

  @Delete('sessions/:id')
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Revoke one remote session' })
  async revokeSession(
    @CurrentUser() user: AuthUser,
    @Param('id') id: string,
  ) {
    return {
      data: await this.auth.revokeSession(user.id, id, user.sessionId),
    };
  }

  @Post('sessions/revoke-others')
  @HttpCode(HttpStatus.OK)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Revoke every session except the current one' })
  async revokeOtherSessions(@CurrentUser() user: AuthUser) {
    return {
      data: await this.auth.revokeOtherSessions(user.id, user.sessionId),
    };
  }

  @Post('change-password')
  @HttpCode(HttpStatus.OK)
  @ApiBearerAuth()
  @Throttle({ auth: { limit: 5, ttl: 60000 } })
  @ApiOperation({ summary: 'Change the password and sign out other sessions' })
  async changePassword(
    @CurrentUser() user: AuthUser,
    @Body() dto: ChangePasswordDto,
  ) {
    return {
      data: await this.auth.changePassword(
        user.id,
        dto.currentPassword,
        dto.newPassword,
        user.sessionId,
      ),
    };
  }

  @Post('step-up')
  @ApiBearerAuth()
  @HttpCode(HttpStatus.OK)
  @Throttle({ auth: { limit: 5, ttl: 60000 } })
  @ApiOperation({ summary: 'Re-verify the password and issue a short-lived step-up token' })
  async stepUp(@CurrentUser() user: AuthUser, @Body() dto: StepUpDto) {
    return { data: await this.auth.stepUp(user.id, dto.password) };
  }

  @Get('email/status')
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Email verification status for the current user' })
  async emailStatus(@CurrentUser() user: AuthUser) {
    return { data: await this.auth.emailStatus(user.id) };
  }

  @Post('email/verification/request')
  @HttpCode(HttpStatus.OK)
  @ApiBearerAuth()
  @Throttle({ auth: { limit: 3, ttl: 60000 } })
  @ApiOperation({ summary: 'Issue a single-use email verification token' })
  async requestEmailVerification(@CurrentUser() user: AuthUser) {
    return { data: await this.auth.requestEmailVerification(user.id) };
  }

  @Public()
  @Throttle({ auth: { limit: 5, ttl: 60000 } })
  @Post('email/verify')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Confirm the email address with a single-use token' })
  async verifyEmail(@Body() dto: VerifyEmailDto) {
    return { data: await this.auth.verifyEmail(dto.token) };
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
