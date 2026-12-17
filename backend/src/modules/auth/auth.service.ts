import { HttpStatus, Injectable, Optional } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import { Locale, User } from '@prisma/client';
import * as bcrypt from 'bcryptjs';
import { createHash, randomBytes, randomUUID } from 'node:crypto';
import { ApiError } from '../../common/api-error';
import { toPublicUser } from '../../common/mappers';
import { PrismaService } from '../../prisma/prisma.service';
import { JwtPayload } from '../../common/types';
import { AuditActions } from '../audit/audit.constants';
import { AuditService } from '../audit/audit.service';
import {
  ForgotPasswordDto,
  LoginDto,
  RegisterDto,
  ResetPasswordDto,
} from './dto/auth.dto';
import { isLocked, lockoutDurationMs } from './lockout';
import { MfaService } from './mfa.service';
import { isSuspended } from '../../common/suspension';
import { RedisService } from '../../redis/redis.service';
import { denylistKey } from '../../common/guards/jwt-auth.guard';

export interface AuthResult {
  user: ReturnType<typeof toPublicUser>;
  accessToken: string;
  refreshToken: string;
  tokenType: 'Bearer';
  expiresIn: number;
}

export interface MfaChallengeResult {
  mfaRequired: true;
  mfaToken: string;
  expiresIn: number;
}

export type LoginResult = AuthResult | MfaChallengeResult;

export interface StepUpResult {
  stepUpToken: string;
  expiresIn: number;
}

@Injectable()
export class AuthService {
  private readonly accessSecret: string;
  private readonly refreshSecret: string;
  private readonly accessTtl: string;
  private readonly refreshTtl: string;
  private readonly resetTtl: string;
  private readonly returnResetToken: boolean;
  private readonly verificationTtl: string;
  private readonly returnVerificationToken: boolean;
  private readonly rounds: number;

  constructor(
    private readonly prisma: PrismaService,
    private readonly jwt: JwtService,
    private readonly config: ConfigService,
    private readonly audit: AuditService,
    private readonly mfa: MfaService,
    @Optional() private readonly redis?: RedisService,
  ) {
    this.accessSecret = this.config.get<string>('JWT_ACCESS_SECRET') ?? '';
    this.refreshSecret = this.config.get<string>('JWT_REFRESH_SECRET') ?? '';
    if (!this.accessSecret || !this.refreshSecret) {
      throw new Error('JWT_ACCESS_SECRET and JWT_REFRESH_SECRET must be configured');
    }
    this.accessTtl = this.config.get<string>('JWT_ACCESS_TTL') ?? '15m';
    this.refreshTtl = this.config.get<string>('JWT_REFRESH_TTL') ?? '7d';
    this.resetTtl = this.config.get<string>('PASSWORD_RESET_TTL') ?? '30m';
    this.returnResetToken =
      this.config.get<string>('NODE_ENV') !== 'production' &&
      this.config.get<string>('PASSWORD_RESET_RETURN_TOKEN') === 'true';
    this.verificationTtl =
      this.config.get<string>('EMAIL_VERIFICATION_TTL') ?? '24h';
    this.returnVerificationToken =
      this.config.get<string>('NODE_ENV') !== 'production' &&
      this.config.get<string>('EMAIL_VERIFICATION_RETURN_TOKEN') === 'true';
    const rounds = Number(this.config.get<string>('BCRYPT_ROUNDS') ?? 12);
    this.rounds = Number.isFinite(rounds) && rounds >= 4 && rounds <= 16 ? rounds : 12;
  }

  async register(dto: RegisterDto, userAgent?: string): Promise<AuthResult> {
    const email = dto.email.trim().toLowerCase();
    const existing = await this.prisma.user.findUnique({ where: { email } });
    if (existing) {
      throw new ApiError(HttpStatus.CONFLICT, 'EMAIL_IN_USE', 'Email is already registered');
    }

    const passwordHash = await bcrypt.hash(dto.password, this.rounds);
    const user = await this.prisma.user.create({
      data: {
        email,
        passwordHash,
        displayName: dto.displayName.trim(),
        locale: dto.locale ?? Locale.en,
      },
    });
    await this.audit.record({
      actorId: user.id,
      action: AuditActions.authRegister,
      targetType: 'user',
      targetId: user.id,
    });
    return this.issueTokens(user, userAgent);
  }

  async login(dto: LoginDto, userAgent?: string): Promise<LoginResult> {
    const email = dto.email.trim().toLowerCase();
    const user = await this.prisma.user.findUnique({ where: { email } });
    if (!user) {
      await this.audit.record({ action: AuditActions.authLoginFailed });
      throw this.invalidCredentials();
    }

    const now = new Date();
    const locked = isLocked(user.lockedUntil, now);
    // Always run bcrypt so a locked account is not distinguishable by timing.
    const passwordOk = await bcrypt.compare(dto.password, user.passwordHash);
    if (locked || !passwordOk) {
      if (!locked) {
        await this.registerFailedAttempt(user.id, user.failedLoginAttempts, now);
      }
      await this.audit.record({
        actorId: user.id,
        action: AuditActions.authLoginFailed,
      });
      throw this.invalidCredentials();
    }

    if ((user.failedLoginAttempts ?? 0) > 0 || user.lockedUntil) {
      await this.prisma.user.update({
        where: { id: user.id },
        data: { failedLoginAttempts: 0, lockedUntil: null },
      });
    }

    await this.assertNotSuspended(user);

    if (user.mfaEnabled) {
      return this.issueMfaChallenge(user.id);
    }    await this.audit.record({
      actorId: user.id,
      action: AuditActions.authLogin,
      targetType: 'user',
      targetId: user.id,
    });
    return this.issueTokens(user, userAgent);
  }

  async issueMfaChallenge(userId: string): Promise<MfaChallengeResult> {
    const mfaToken = await this.jwt.signAsync(
      { sub: userId, type: 'mfa' },
      { secret: this.accessSecret, expiresIn: '5m' as never },
    );
    return { mfaRequired: true, mfaToken, expiresIn: 300 };
  }

  async completeMfaChallenge(
    mfaToken: string,
    code: string,
    userAgent?: string,
  ): Promise<AuthResult> {
    let payload: JwtPayload;
    try {
      payload = await this.jwt.verifyAsync<JwtPayload>(mfaToken, {
        secret: this.accessSecret,
      });
    } catch {
      throw new ApiError(
        HttpStatus.UNAUTHORIZED,
        'INVALID_MFA_TOKEN',
        'The MFA challenge is invalid or expired',
      );
    }
    if (payload.type !== 'mfa' || !payload.sub) {
      throw new ApiError(
        HttpStatus.UNAUTHORIZED,
        'INVALID_MFA_TOKEN',
        'The MFA challenge is invalid or expired',
      );
    }
    await this.mfa.verify(payload.sub, code);
    const user = await this.prisma.user.findUnique({ where: { id: payload.sub } });
    if (!user) {
      throw new ApiError(HttpStatus.UNAUTHORIZED, 'INVALID_MFA_TOKEN', 'User not found');
    }
    await this.assertNotSuspended(user);
    await this.audit.record({
      actorId: user.id,
      action: AuditActions.authLogin,
      targetType: 'user',
      targetId: user.id,
      metadata: { factor: 'mfa' },
    });
    return this.issueTokens(user, userAgent);
  }

  async stepUp(userId: string, password: string): Promise<StepUpResult> {
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user || !(await bcrypt.compare(password, user.passwordHash))) {
      throw this.invalidCredentials();
    }
    const stepUpToken = await this.jwt.signAsync(
      { sub: user.id, type: 'step_up' },
      { secret: this.accessSecret, expiresIn: '5m' as never },
    );
    await this.audit.record({
      actorId: user.id,
      action: AuditActions.authStepUp,
      targetType: 'user',
      targetId: user.id,
    });
    return { stepUpToken, expiresIn: 300 };
  }

  private invalidCredentials(): ApiError {
    return new ApiError(
      HttpStatus.UNAUTHORIZED,
      'INVALID_CREDENTIALS',
      'Invalid email or password',
    );
  }

  /// Rejects sign-in and token rotation while an account is suspended, so a
  /// suspension takes full effect within one access-token lifetime.
  private async assertNotSuspended(user: User): Promise<void> {
    if (!isSuspended(user)) return;
    await this.audit.record({
      actorId: user.id,
      action: AuditActions.authLoginFailed,
      metadata: { suspended: true },
    });
    throw new ApiError(
      HttpStatus.FORBIDDEN,
      'ACCOUNT_SUSPENDED',
      'This account is suspended',
    );
  }

  private async registerFailedAttempt(
    userId: string,
    previousAttempts: number,
    now: Date,
  ): Promise<void> {
    const attempts = (previousAttempts ?? 0) + 1;
    const durationMs = lockoutDurationMs(attempts);
    await this.prisma.user.update({
      where: { id: userId },
      data: {
        failedLoginAttempts: attempts,
        ...(durationMs > 0 ? { lockedUntil: new Date(now.getTime() + durationMs) } : {}),
      },
    });
    if (durationMs > 0) {
      await this.audit.record({
        actorId: userId,
        action: AuditActions.authAccountLocked,
        targetType: 'user',
        targetId: userId,
        metadata: { failedAttempts: attempts, lockedForMs: durationMs },
      });
    }
  }

  async refresh(refreshToken: string): Promise<AuthResult> {
    let payload: JwtPayload;
    try {
      payload = await this.jwt.verifyAsync<JwtPayload>(refreshToken, {
        secret: this.refreshSecret,
      });
    } catch {
      throw new ApiError(
        HttpStatus.UNAUTHORIZED,
        'INVALID_REFRESH_TOKEN',
        'Refresh token is invalid or expired',
      );
    }
    if (payload.type !== 'refresh' || !payload.sub || !payload.jti) {
      throw new ApiError(
        HttpStatus.UNAUTHORIZED,
        'INVALID_REFRESH_TOKEN',
        'Refresh token has an invalid payload',
      );
    }

    const stored = await this.prisma.refreshToken.findUnique({
      where: { jti: payload.jti },
    });

    // A revoked token presented again means the token family leaked (the
    // legitimate client rotates once; a thief replays). Revoke every active
    // refresh token for the user so both parties must sign in again.
    if (stored && stored.userId === payload.sub && stored.revokedAt) {
      await this.prisma.refreshToken.updateMany({
        where: { userId: payload.sub, revokedAt: null },
        data: { revokedAt: new Date() },
      });
      await this.audit.record({
        actorId: payload.sub,
        action: AuditActions.authRefreshReuse,
        targetType: 'user',
        targetId: payload.sub,
      });
      throw new ApiError(
        HttpStatus.UNAUTHORIZED,
        'INVALID_REFRESH_TOKEN',
        'Refresh token reuse detected; all sessions revoked',
      );
    }

    if (
      !stored ||
      stored.userId !== payload.sub ||
      stored.revokedAt ||
      stored.expiresAt.getTime() <= Date.now() ||
      !(await bcrypt.compare(refreshToken, stored.tokenHash))
    ) {
      throw new ApiError(
        HttpStatus.UNAUTHORIZED,
        'INVALID_REFRESH_TOKEN',
        'Refresh token is no longer valid',
      );
    }

    const user = await this.prisma.user.findUnique({ where: { id: payload.sub } });
    if (!user) {
      throw new ApiError(HttpStatus.UNAUTHORIZED, 'INVALID_REFRESH_TOKEN', 'User not found');
    }
    await this.assertNotSuspended(user);

    await this.prisma.refreshToken.update({
      where: { id: stored.id },
      data: { revokedAt: new Date() },
    });
    return this.issueTokens(user, stored.userAgent ?? undefined);
  }

  async listSessions(
    userId: string,
    currentSessionId?: string,
  ): Promise<
    Array<{
      id: string;
      userAgent: string | null;
      createdAt: Date;
      lastUsedAt: Date;
      expiresAt: Date;
      current: boolean;
    }>
  > {
    const sessions = await this.prisma.refreshToken.findMany({
      where: { userId, revokedAt: null, expiresAt: { gt: new Date() } },
      orderBy: [{ lastUsedAt: 'desc' }, { createdAt: 'desc' }],
    });
    return sessions.map((session) => ({
      id: session.id,
      userAgent: session.userAgent,
      createdAt: session.createdAt,
      lastUsedAt: session.lastUsedAt,
      expiresAt: session.expiresAt,
      current: session.jti === currentSessionId,
    }));
  }

  async revokeSession(
    userId: string,
    sessionId: string,
    currentSessionId?: string,
  ): Promise<{ revoked: boolean }> {
    const session = await this.prisma.refreshToken.findFirst({
      where: { id: sessionId, userId, revokedAt: null },
      select: { id: true, jti: true },
    });
    if (!session) {
      throw new ApiError(HttpStatus.NOT_FOUND, 'SESSION_NOT_FOUND', 'Session not found');
    }
    if (session.jti === currentSessionId) {
      throw new ApiError(
        HttpStatus.BAD_REQUEST,
        'SESSION_CURRENT',
        'The current session cannot be revoked; sign out instead',
      );
    }
    await this.prisma.refreshToken.update({
      where: { id: session.id },
      data: { revokedAt: new Date() },
    });
    await this.audit.record({
      actorId: userId,
      action: AuditActions.authSessionRevoked,
      targetType: 'session',
      targetId: session.id,
    });
    return { revoked: true };
  }

  async revokeOtherSessions(
    userId: string,
    currentSessionId?: string,
  ): Promise<{ revoked: number }> {
    const result = await this.prisma.refreshToken.updateMany({
      where: {
        userId,
        revokedAt: null,
        ...(currentSessionId ? { jti: { not: currentSessionId } } : {}),
      },
      data: { revokedAt: new Date() },
    });
    await this.audit.record({
      actorId: userId,
      action: AuditActions.authSessionsRevokedAll,
      targetType: 'user',
      targetId: userId,
      metadata: { revoked: result.count },
    });
    return { revoked: result.count };
  }

  async changePassword(
    userId: string,
    currentPassword: string,
    newPassword: string,
    currentSessionId?: string,
  ): Promise<{ changed: boolean }> {
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user || !(await bcrypt.compare(currentPassword, user.passwordHash))) {
      throw new ApiError(
        HttpStatus.UNAUTHORIZED,
        'INVALID_CREDENTIALS',
        'The current password is incorrect',
      );
    }
    if (currentPassword === newPassword) {
      throw new ApiError(
        HttpStatus.BAD_REQUEST,
        'PASSWORD_UNCHANGED',
        'Choose a password different from the current one',
      );
    }
    const passwordHash = await bcrypt.hash(newPassword, this.rounds);
    await this.prisma.$transaction([
      this.prisma.user.update({ where: { id: userId }, data: { passwordHash } }),
      this.prisma.refreshToken.updateMany({
        where: {
          userId,
          revokedAt: null,
          ...(currentSessionId ? { jti: { not: currentSessionId } } : {}),
        },
        data: { revokedAt: new Date() },
      }),
    ]);
    await this.audit.record({
      actorId: userId,
      action: AuditActions.authPasswordChanged,
      targetType: 'user',
      targetId: userId,
    });
    return { changed: true };
  }

  async logout(
    userId: string,
    refreshToken?: string,
    sessionId?: string,
  ): Promise<{ revoked: boolean }> {
    if (sessionId && this.redis) {
      // The access token stays cryptographically valid until it expires; a
      // Redis denylist entry makes logout immediate. Best effort: if Redis is
      // unavailable the token simply expires (fail-open, max access TTL).
      await this.redis
        .set(denylistKey(sessionId), '1', Math.ceil(this.ttlToMs(this.accessTtl) / 1000))
        .catch(() => undefined);
    }
    await this.audit.record({
      actorId: userId,
      action: AuditActions.authLogout,
      targetType: 'user',
      targetId: userId,
    });
    if (refreshToken) {
      try {
        const payload = await this.jwt.verifyAsync<JwtPayload>(refreshToken, {
          secret: this.refreshSecret,
        });
        if (payload.jti) {
          await this.prisma.refreshToken.updateMany({
            where: { jti: payload.jti, userId, revokedAt: null },
            data: { revokedAt: new Date() },
          });
        }
      } catch {
        return { revoked: false };
      }
      return { revoked: true };
    }
    await this.prisma.refreshToken.updateMany({
      where: { userId, revokedAt: null },
      data: { revokedAt: new Date() },
    });
    return { revoked: true };
  }

  async emailStatus(
    userId: string,
  ): Promise<{ email: string; verified: boolean }> {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { email: true, emailVerifiedAt: true },
    });
    if (!user) {
      throw new ApiError(HttpStatus.NOT_FOUND, 'USER_NOT_FOUND', 'User not found');
    }
    return { email: user.email, verified: user.emailVerifiedAt != null };
  }

  async requestEmailVerification(userId: string): Promise<{
    accepted: boolean;
    alreadyVerified: boolean;
    verificationToken?: string;
  }> {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { id: true, emailVerifiedAt: true },
    });
    if (!user) {
      throw new ApiError(HttpStatus.NOT_FOUND, 'USER_NOT_FOUND', 'User not found');
    }
    if (user.emailVerifiedAt) {
      return { accepted: true, alreadyVerified: true };
    }

    const token = randomBytes(32).toString('hex');
    await this.prisma.emailVerificationToken.updateMany({
      where: { userId, usedAt: null },
      data: { usedAt: new Date() },
    });
    await this.prisma.emailVerificationToken.create({
      data: {
        userId,
        lookupHash: createHash('sha256').update(token).digest('hex'),
        tokenHash: await bcrypt.hash(token, this.rounds),
        expiresAt: new Date(Date.now() + this.ttlToMs(this.verificationTtl)),
      },
    });
    await this.audit.record({
      actorId: userId,
      action: AuditActions.emailVerificationRequested,
      targetType: 'user',
      targetId: userId,
    });
    return {
      accepted: true,
      alreadyVerified: false,
      ...(this.returnVerificationToken ? { verificationToken: token } : {}),
    };
  }

  async verifyEmail(token: string): Promise<{ verified: boolean }> {
    const lookupHash = createHash('sha256').update(token).digest('hex');
    const record = await this.prisma.emailVerificationToken.findUnique({
      where: { lookupHash },
    });
    if (
      !record ||
      record.usedAt ||
      record.expiresAt.getTime() <= Date.now() ||
      !(await bcrypt.compare(token, record.tokenHash))
    ) {
      throw new ApiError(
        HttpStatus.BAD_REQUEST,
        'INVALID_VERIFICATION_TOKEN',
        'Verification token is invalid or expired',
      );
    }

    const now = new Date();
    await this.prisma.$transaction([
      this.prisma.user.update({
        where: { id: record.userId },
        data: { emailVerifiedAt: now },
      }),
      this.prisma.emailVerificationToken.update({
        where: { id: record.id },
        data: { usedAt: now },
      }),
      this.prisma.emailVerificationToken.updateMany({
        where: { userId: record.userId, id: { not: record.id }, usedAt: null },
        data: { usedAt: now },
      }),
    ]);
    await this.audit.record({
      actorId: record.userId,
      action: AuditActions.emailVerified,
      targetType: 'user',
      targetId: record.userId,
    });
    return { verified: true };
  }

  async forgotPassword(
    dto: ForgotPasswordDto,
  ): Promise<{ accepted: boolean; message: string; resetToken?: string }> {
    const generic = {
      accepted: true,
      message: 'If the account exists, a password reset link has been sent.',
    };
    const email = dto.email.trim().toLowerCase();
    const user = await this.prisma.user.findUnique({
      where: { email },
      select: { id: true },
    });
    if (!user) return generic;

    await this.audit.record({
      actorId: user.id,
      action: AuditActions.passwordResetRequested,
      targetType: 'user',
      targetId: user.id,
    });
    const token = randomBytes(32).toString('hex');
    await this.prisma.passwordResetToken.create({
      data: {
        userId: user.id,
        lookupHash: createHash('sha256').update(token).digest('hex'),
        tokenHash: await bcrypt.hash(token, this.rounds),
        expiresAt: new Date(Date.now() + this.ttlToMs(this.resetTtl)),
      },
    });
    return this.returnResetToken ? { ...generic, resetToken: token } : generic;
  }

  async resetPassword(dto: ResetPasswordDto): Promise<{ reset: boolean }> {
    const lookupHash = createHash('sha256').update(dto.token).digest('hex');
    const record = await this.prisma.passwordResetToken.findUnique({
      where: { lookupHash },
    });
    if (
      !record ||
      record.usedAt ||
      record.expiresAt.getTime() <= Date.now() ||
      !(await bcrypt.compare(dto.token, record.tokenHash))
    ) {
      throw new ApiError(
        HttpStatus.BAD_REQUEST,
        'INVALID_RESET_TOKEN',
        'Reset token is invalid or expired',
      );
    }

    const passwordHash = await bcrypt.hash(dto.password, this.rounds);
    await this.prisma.$transaction([
      this.prisma.user.update({
        where: { id: record.userId },
        data: { passwordHash, failedLoginAttempts: 0, lockedUntil: null },
      }),
      this.prisma.passwordResetToken.update({
        where: { id: record.id },
        data: { usedAt: new Date() },
      }),
      this.prisma.passwordResetToken.updateMany({
        where: { userId: record.userId, id: { not: record.id }, usedAt: null },
        data: { usedAt: new Date() },
      }),
      this.prisma.refreshToken.updateMany({
        where: { userId: record.userId, revokedAt: null },
        data: { revokedAt: new Date() },
      }),
    ]);
    await this.audit.record({
      actorId: record.userId,
      action: AuditActions.passwordResetCompleted,
      targetType: 'user',
      targetId: record.userId,
    });
    return { reset: true };
  }

  private async issueTokens(user: User, userAgent?: string): Promise<AuthResult> {
    const jti = randomUUID();
    const accessToken = await this.jwt.signAsync(
      {
        sub: user.id,
        email: user.email,
        role: user.role,
        type: 'access',
        sid: jti,
      },
      { secret: this.accessSecret, expiresIn: this.accessTtl as never },
    );

    const refreshToken = await this.jwt.signAsync(
      { sub: user.id, jti, type: 'refresh' },
      { secret: this.refreshSecret, expiresIn: this.refreshTtl as never },
    );

    await this.prisma.refreshToken.create({
      data: {
        userId: user.id,
        jti,
        tokenHash: await bcrypt.hash(refreshToken, this.rounds),
        userAgent: userAgent?.slice(0, 255),
        expiresAt: new Date(Date.now() + this.ttlToMs(this.refreshTtl)),
      },
    });

    return {
      user: toPublicUser(user),
      accessToken,
      refreshToken,
      tokenType: 'Bearer',
      expiresIn: Math.floor(this.ttlToMs(this.accessTtl) / 1000),
    };
  }

  private ttlToMs(ttl: string): number {
    const match = /^(\d+)([smhd])$/.exec(ttl.trim());
    if (!match) return 15 * 60 * 1000;
    const amount = Number(match[1]);
    const factor =
      match[2] === 's'
        ? 1000
        : match[2] === 'm'
          ? 60_000
          : match[2] === 'h'
            ? 3_600_000
            : 86_400_000;
    return amount * factor;
  }
}
