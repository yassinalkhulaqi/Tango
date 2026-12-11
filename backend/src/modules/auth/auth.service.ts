import { HttpStatus, Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import { Locale, User } from '@prisma/client';
import * as bcrypt from 'bcryptjs';
import { createHash, randomBytes, randomUUID } from 'node:crypto';
import { ApiError } from '../../common/api-error';
import { toPublicUser } from '../../common/mappers';
import {
  generateRecoveryCodes,
  generateTotpSecret,
  normalizeRecoveryCode,
  otpauthUri,
  verifyTotp,
} from '../../common/totp';
import { PrismaService } from '../../prisma/prisma.service';
import { JwtPayload } from '../../common/types';
import {
  ForgotPasswordDto,
  LoginDto,
  RegisterDto,
  ResetPasswordDto,
} from './dto/auth.dto';

export interface AuthResult {
  user: ReturnType<typeof toPublicUser>;
  accessToken: string;
  refreshToken: string;
  tokenType: 'Bearer';
  expiresIn: number;
}

export interface MfaChallenge {
  mfaRequired: true;
  challengeToken: string;
}

@Injectable()
export class AuthService {
  private readonly accessSecret: string;
  private readonly refreshSecret: string;
  private readonly accessTtl: string;
  private readonly refreshTtl: string;
  private readonly resetTtl: string;
  private readonly returnResetToken: boolean;
  private readonly rounds: number;

  constructor(
    private readonly prisma: PrismaService,
    private readonly jwt: JwtService,
    private readonly config: ConfigService,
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
    const rounds = Number(this.config.get<string>('BCRYPT_ROUNDS') ?? 12);
    this.rounds = Number.isFinite(rounds) && rounds >= 4 && rounds <= 16 ? rounds : 12;
  }

  async register(dto: RegisterDto): Promise<AuthResult> {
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
    return this.issueTokens(user);
  }

  async login(dto: LoginDto): Promise<AuthResult | MfaChallenge> {
    const email = dto.email.trim().toLowerCase();
    const user = await this.prisma.user.findUnique({ where: { email } });
    if (!user || !(await bcrypt.compare(dto.password, user.passwordHash))) {
      throw new ApiError(
        HttpStatus.UNAUTHORIZED,
        'INVALID_CREDENTIALS',
        'Invalid email or password',
      );
    }
    if (user.mfaEnabled) return this.issueMfaChallenge(user);
    return this.issueTokens(user);
  }

  async mfaSetup(userId: string): Promise<{ secret: string; otpauthUri: string }> {
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user) {
      throw new ApiError(HttpStatus.NOT_FOUND, 'USER_NOT_FOUND', 'User not found');
    }
    if (user.mfaEnabled) {
      throw new ApiError(
        HttpStatus.CONFLICT,
        'MFA_ALREADY_ENABLED',
        'Multi-factor authentication is already enabled',
      );
    }
    const secret = generateTotpSecret();
    await this.prisma.user.update({
      where: { id: userId },
      data: { mfaSecret: secret },
    });
    return {
      secret,
      otpauthUri: otpauthUri({ issuer: 'CodeBro', account: user.email, secret }),
    };
  }

  async mfaEnable(
    userId: string,
    code: string,
  ): Promise<{ enabled: boolean; recoveryCodes: string[] }> {
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user) {
      throw new ApiError(HttpStatus.NOT_FOUND, 'USER_NOT_FOUND', 'User not found');
    }
    if (user.mfaEnabled) {
      throw new ApiError(
        HttpStatus.CONFLICT,
        'MFA_ALREADY_ENABLED',
        'Multi-factor authentication is already enabled',
      );
    }
    if (!user.mfaSecret) {
      throw new ApiError(
        HttpStatus.BAD_REQUEST,
        'MFA_NOT_STARTED',
        'Start the MFA setup before confirming a code',
      );
    }
    if (!verifyTotp(user.mfaSecret, code)) {
      throw new ApiError(
        HttpStatus.UNAUTHORIZED,
        'MFA_INVALID_CODE',
        'The authenticator code is invalid or expired',
      );
    }

    const recoveryCodes = generateRecoveryCodes();
    const hashedCodes = await Promise.all(
      recoveryCodes.map((plain) => bcrypt.hash(normalizeRecoveryCode(plain), this.rounds)),
    );
    await this.prisma.user.update({
      where: { id: userId },
      data: { mfaEnabled: true, mfaRecoveryCodes: hashedCodes },
    });
    return { enabled: true, recoveryCodes };
  }

  async mfaDisable(userId: string, password: string): Promise<{ enabled: boolean }> {
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user || !(await bcrypt.compare(password, user.passwordHash))) {
      throw new ApiError(
        HttpStatus.UNAUTHORIZED,
        'INVALID_CREDENTIALS',
        'Invalid password',
      );
    }
    await this.prisma.user.update({
      where: { id: userId },
      data: { mfaEnabled: false, mfaSecret: null, mfaRecoveryCodes: [] },
    });
    return { enabled: false };
  }

  async mfaVerify(challengeToken: string, code: string): Promise<AuthResult> {
    const userId = await this.userIdFromChallenge(challengeToken);
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user || !user.mfaEnabled || !user.mfaSecret) {
      throw new ApiError(
        HttpStatus.UNAUTHORIZED,
        'MFA_NOT_ENABLED',
        'Multi-factor authentication is not active for this account',
      );
    }
    if (!verifyTotp(user.mfaSecret, code)) {
      throw new ApiError(
        HttpStatus.UNAUTHORIZED,
        'MFA_INVALID_CODE',
        'The authenticator code is invalid or expired',
      );
    }
    return this.issueTokens(user);
  }

  async mfaRecovery(challengeToken: string, code: string): Promise<AuthResult> {
    const userId = await this.userIdFromChallenge(challengeToken);
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user || !user.mfaEnabled) {
      throw new ApiError(
        HttpStatus.UNAUTHORIZED,
        'MFA_NOT_ENABLED',
        'Multi-factor authentication is not active for this account',
      );
    }

    const normalized = normalizeRecoveryCode(code);
    let matchIndex = -1;
    for (let i = 0; i < user.mfaRecoveryCodes.length; i++) {
      if (await bcrypt.compare(normalized, user.mfaRecoveryCodes[i])) {
        matchIndex = i;
        break;
      }
    }
    if (matchIndex < 0) {
      throw new ApiError(
        HttpStatus.UNAUTHORIZED,
        'MFA_INVALID_CODE',
        'That recovery code is not valid',
      );
    }

    const remaining = [...user.mfaRecoveryCodes];
    remaining.splice(matchIndex, 1);
    await this.prisma.user.update({
      where: { id: user.id },
      data: { mfaRecoveryCodes: remaining },
    });
    return this.issueTokens(user);
  }

  private async issueMfaChallenge(user: User): Promise<MfaChallenge> {
    const challengeToken = await this.jwt.signAsync(
      { sub: user.id, type: 'mfa' },
      { secret: this.accessSecret, expiresIn: '5m' },
    );
    return { mfaRequired: true, challengeToken };
  }

  private async userIdFromChallenge(token: string): Promise<string> {
    try {
      const payload = await this.jwt.verifyAsync<{ sub?: string; type?: string }>(token, {
        secret: this.accessSecret,
      });
      if (payload.type !== 'mfa' || !payload.sub) throw new Error('bad challenge');
      return payload.sub;
    } catch {
      throw new ApiError(
        HttpStatus.UNAUTHORIZED,
        'INVALID_MFA_CHALLENGE',
        'The MFA challenge is invalid or expired',
      );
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

    await this.prisma.refreshToken.update({
      where: { id: stored.id },
      data: { revokedAt: new Date() },
    });
    return this.issueTokens(user);
  }

  async logout(userId: string, refreshToken?: string): Promise<{ revoked: boolean }> {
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
        data: { passwordHash },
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
    return { reset: true };
  }

  private async issueTokens(user: User): Promise<AuthResult> {
    const accessToken = await this.jwt.signAsync(
      {
        sub: user.id,
        email: user.email,
        role: user.role,
        type: 'access',
      },
      { secret: this.accessSecret, expiresIn: this.accessTtl as never },
    );

    const jti = randomUUID();
    const refreshToken = await this.jwt.signAsync(
      { sub: user.id, jti, type: 'refresh' },
      { secret: this.refreshSecret, expiresIn: this.refreshTtl as never },
    );

    await this.prisma.refreshToken.create({
      data: {
        userId: user.id,
        jti,
        tokenHash: await bcrypt.hash(refreshToken, this.rounds),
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
