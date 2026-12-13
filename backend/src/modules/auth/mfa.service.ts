import { HttpStatus, Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { createHash, randomBytes, timingSafeEqual } from 'node:crypto';
import { ApiError } from '../../common/api-error';
import { PrismaService } from '../../prisma/prisma.service';
import { AuditActions } from '../audit/audit.constants';
import { AuditService } from '../audit/audit.service';
import { MfaCrypto } from './mfa-crypto';
import { base32Decode, base32Encode, verifyTotp } from './totp';

export interface MfaStatus {
  enabled: boolean;
  pending: boolean;
}

export interface MfaEnrollment {
  secret: string;
  otpauthUri: string;
}

const RECOVERY_CODE_COUNT = 10;
const RECOVERY_CODE_BYTES = 10;

export function buildOtpauthUri(email: string, secret: string): string {
  const label = encodeURIComponent(`CodeBro:${email}`);
  const params = new URLSearchParams({
    secret,
    issuer: 'CodeBro',
    algorithm: 'SHA1',
    digits: '6',
    period: '30',
  });
  return `otpauth://totp/${label}?${params.toString()}`;
}

export function formatRecoveryCode(raw: Buffer): string {
  const chars = base32Encode(raw);
  return chars.match(/.{1,4}/g)?.join('-') ?? chars;
}

export function normalizeRecoveryCode(code: string): string {
  return code.toUpperCase().replace(/[^A-Z2-7]/g, '');
}

export function hashRecoveryCode(code: string): string {
  return createHash('sha256').update(normalizeRecoveryCode(code)).digest('hex');
}

export function generateRecoveryCodes(): string[] {
  return Array.from({ length: RECOVERY_CODE_COUNT }, () =>
    formatRecoveryCode(randomBytes(RECOVERY_CODE_BYTES)),
  );
}

@Injectable()
export class MfaService {
  private readonly crypto: MfaCrypto;

  constructor(
    private readonly prisma: PrismaService,
    private readonly config: ConfigService,
    private readonly audit: AuditService,
  ) {
    this.crypto = MfaCrypto.fromConfig({
      mfaEncryptionKey: this.config.get<string>('MFA_ENCRYPTION_KEY'),
      jwtAccessSecret: this.config.get<string>('JWT_ACCESS_SECRET'),
    });
  }

  async status(userId: string): Promise<MfaStatus> {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { mfaEnabled: true, mfaSecret: true },
    });
    if (!user) throw this.userNotFound();
    return {
      enabled: user.mfaEnabled,
      pending: !user.mfaEnabled && Boolean(user.mfaSecret),
    };
  }

  async enroll(userId: string): Promise<MfaEnrollment> {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { email: true, mfaEnabled: true },
    });
    if (!user) throw this.userNotFound();
    if (user.mfaEnabled) {
      throw new ApiError(
        HttpStatus.CONFLICT,
        'MFA_ALREADY_ENABLED',
        'Two-factor authentication is already enabled',
      );
    }
    const secret = base32Encode(randomBytes(20));
    await this.prisma.user.update({
      where: { id: userId },
      data: { mfaSecret: this.crypto.encrypt(secret), mfaEnabled: false },
    });
    await this.audit.record({
      actorId: userId,
      action: AuditActions.mfaEnrollmentStarted,
      targetType: 'user',
      targetId: userId,
    });
    return { secret, otpauthUri: buildOtpauthUri(user.email, secret) };
  }

  async confirm(userId: string, code: string): Promise<string[]> {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { mfaEnabled: true, mfaSecret: true },
    });
    if (!user) throw this.userNotFound();
    if (user.mfaEnabled) {
      throw new ApiError(
        HttpStatus.CONFLICT,
        'MFA_ALREADY_ENABLED',
        'Two-factor authentication is already enabled',
      );
    }
    if (!user.mfaSecret) {
      throw new ApiError(
        HttpStatus.BAD_REQUEST,
        'MFA_NOT_STARTED',
        'Start enrollment before confirming a code',
      );
    }
    const secret = base32Decode(this.crypto.decrypt(user.mfaSecret));
    if (!verifyTotp(secret, code)) {
      await this.audit.record({
        actorId: userId,
        action: AuditActions.mfaChallengeFailed,
        targetType: 'user',
        targetId: userId,
        metadata: { phase: 'confirm' },
      });
      throw this.invalidCode();
    }

    const codes = generateRecoveryCodes();
    await this.prisma.$transaction([
      this.prisma.user.update({
        where: { id: userId },
        data: { mfaEnabled: true },
      }),
      this.prisma.mfaRecoveryCode.deleteMany({ where: { userId } }),
      ...codes.map((recoveryCode) =>
        this.prisma.mfaRecoveryCode.create({
          data: { userId, codeHash: hashRecoveryCode(recoveryCode) },
        }),
      ),
    ]);
    await this.audit.record({
      actorId: userId,
      action: AuditActions.mfaEnabled,
      targetType: 'user',
      targetId: userId,
    });
    return codes;
  }

  /**
   * Accepts a TOTP code or a single-use recovery code. Returns which factor
   * matched so callers can audit recovery use.
   */
  async verify(userId: string, code: string): Promise<'totp' | 'recovery'> {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { mfaEnabled: true, mfaSecret: true },
    });
    if (!user?.mfaEnabled || !user.mfaSecret) {
      throw new ApiError(
        HttpStatus.BAD_REQUEST,
        'MFA_NOT_ENABLED',
        'Two-factor authentication is not enabled',
      );
    }

    const secret = base32Decode(this.crypto.decrypt(user.mfaSecret));
    if (verifyTotp(secret, code)) return 'totp';

    const normalized = normalizeRecoveryCode(code);
    if (normalized.length > 0) {
      const hash = Buffer.from(hashRecoveryCode(normalized));
      const candidates = await this.prisma.mfaRecoveryCode.findMany({
        where: { userId, usedAt: null },
      });
      for (const candidate of candidates) {
        const stored = Buffer.from(candidate.codeHash);
        if (stored.length === hash.length && timingSafeEqual(stored, hash)) {
          await this.prisma.mfaRecoveryCode.update({
            where: { id: candidate.id },
            data: { usedAt: new Date() },
          });
          await this.audit.record({
            actorId: userId,
            action: AuditActions.mfaRecoveryUsed,
            targetType: 'user',
            targetId: userId,
          });
          return 'recovery';
        }
      }
    }

    await this.audit.record({
      actorId: userId,
      action: AuditActions.mfaChallengeFailed,
      targetType: 'user',
      targetId: userId,
    });
    throw this.invalidCode();
  }

  async disable(userId: string, code: string): Promise<void> {
    await this.verify(userId, code);
    await this.prisma.$transaction([
      this.prisma.user.update({
        where: { id: userId },
        data: { mfaEnabled: false, mfaSecret: null },
      }),
      this.prisma.mfaRecoveryCode.deleteMany({ where: { userId } }),
    ]);
    await this.audit.record({
      actorId: userId,
      action: AuditActions.mfaDisabled,
      targetType: 'user',
      targetId: userId,
    });
  }

  async regenerateRecoveryCodes(userId: string, code: string): Promise<string[]> {
    await this.verify(userId, code);
    const codes = generateRecoveryCodes();
    await this.prisma.$transaction([
      this.prisma.mfaRecoveryCode.deleteMany({ where: { userId } }),
      ...codes.map((recoveryCode) =>
        this.prisma.mfaRecoveryCode.create({
          data: { userId, codeHash: hashRecoveryCode(recoveryCode) },
        }),
      ),
    ]);
    await this.audit.record({
      actorId: userId,
      action: AuditActions.mfaRecoveryCodesRegenerated,
      targetType: 'user',
      targetId: userId,
    });
    return codes;
  }

  private invalidCode(): ApiError {
    return new ApiError(
      HttpStatus.BAD_REQUEST,
      'INVALID_MFA_CODE',
      'That verification code is not valid',
    );
  }

  private userNotFound(): ApiError {
    return new ApiError(HttpStatus.NOT_FOUND, 'USER_NOT_FOUND', 'User not found');
  }
}
