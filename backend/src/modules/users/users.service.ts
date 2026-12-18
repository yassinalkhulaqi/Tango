import { HttpStatus, Inject, Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import * as bcrypt from 'bcryptjs';
import { ApiError } from '../../common/api-error';
import { toPublicProfile, toPublicUser } from '../../common/mappers';
import { paginate, Paginated } from '../../common/pagination';
import { PrismaService } from '../../prisma/prisma.service';
import { AuditActions } from '../audit/audit.constants';
import { AuditService } from '../audit/audit.service';
import { sniffImage } from '../media/image';
import { FILE_STORAGE, FileStorage } from '../media/storage';
import {
  DeleteAccountDto,
  SearchUsersDto,
  UpdateProfileDto,
  UpdateSettingsDto,
} from './dto/users.dto';

@Injectable()
export class UsersService {
  static readonly maxAvatarBytes = 2 * 1024 * 1024;

  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
    @Inject(FILE_STORAGE) private readonly storage: FileStorage,
  ) {}

  async updateAvatar(
    userId: string,
    file?: { buffer?: Buffer; mimetype?: string; size?: number },
  ) {
    const bytes = file?.buffer;
    if (!bytes || bytes.length === 0) {
      throw new ApiError(
        HttpStatus.BAD_REQUEST,
        'AVATAR_REQUIRED',
        'Upload an image file in the "file" field',
      );
    }
    if (bytes.length > UsersService.maxAvatarBytes) {
      throw new ApiError(
        HttpStatus.PAYLOAD_TOO_LARGE,
        'AVATAR_TOO_LARGE',
        'Avatar must be at most 2 MB',
      );
    }
    const image = sniffImage(bytes);
    if (!image) {
      throw new ApiError(
        HttpStatus.UNSUPPORTED_MEDIA_TYPE,
        'UNSUPPORTED_AVATAR',
        'Avatar must be a PNG, JPEG or WebP image',
      );
    }

    const previous = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { avatarUrl: true },
    });
    const stored = await this.storage.save({
      userId,
      bytes,
      extension: image.extension,
      contentType: image.contentType,
    });
    const updated = await this.prisma.user.update({
      where: { id: userId },
      data: { avatarUrl: stored.url },
    });
    const previousUrl = previous?.avatarUrl ?? '';
    if (previousUrl.includes('/media/avatars/')) {
      await this.storage.delete(previousUrl.split('/').pop() ?? '');
    }
    return toPublicUser(updated);
  }

  async exportData(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      include: {
        enrollments: true,
        lessonProgress: true,
        quizAttempts: true,
        xpTransactions: true,
        streakEvents: true,
        badges: true,
        posts: true,
        postLikes: true,
        postComments: true,
        notifications: true,
        dailyQuests: true,
      },
    });
    if (!user) {
      throw new ApiError(HttpStatus.NOT_FOUND, 'USER_NOT_FOUND', 'User not found');
    }
    await this.audit.record({
      actorId: userId,
      action: AuditActions.accountExported,
      targetType: 'user',
      targetId: userId,
    });
    const {
      passwordHash: _passwordHash,
      mfaSecret: _mfaSecret,
      ...exportable
    } = user;
    return { exportedAt: new Date().toISOString(), ...exportable };
  }

  async deleteAccount(userId: string, dto: DeleteAccountDto) {
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user) {
      throw new ApiError(HttpStatus.NOT_FOUND, 'USER_NOT_FOUND', 'User not found');
    }
    if (!(await bcrypt.compare(dto.password, user.passwordHash))) {
      throw new ApiError(
        HttpStatus.UNAUTHORIZED,
        'INVALID_CREDENTIALS',
        'The password is incorrect',
      );
    }
    await this.prisma.user.delete({ where: { id: userId } });
    await this.audit.record({
      actorId: null,
      action: AuditActions.accountDeleted,
      targetType: 'user',
      targetId: userId,
    });
    return { deleted: true };
  }

  async adminOverview() {
    const [users, courses, enrollments, badges] = await Promise.all([
      this.prisma.user.count(),
      this.prisma.course.count(),
      this.prisma.enrollment.count(),
      this.prisma.userBadge.count(),
    ]);
    return { users, courses, enrollments, badges };
  }

  async me(userId: string) {
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user) throw new ApiError(HttpStatus.NOT_FOUND, 'USER_NOT_FOUND', 'User not found');
    return toPublicUser(user);
  }

  async updateProfile(userId: string, dto: UpdateProfileDto) {
    const user = await this.prisma.user.update({
      where: { id: userId },
      data: {
        ...(dto.displayName !== undefined ? { displayName: dto.displayName } : {}),
        ...(dto.avatarUrl !== undefined ? { avatarUrl: dto.avatarUrl } : {}),
        ...(dto.bio !== undefined ? { bio: dto.bio } : {}),
        ...(dto.locale !== undefined ? { locale: dto.locale } : {}),
      },
    });
    return toPublicUser(user);
  }

  async getSettings(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { settings: true, locale: true },
    });
    if (!user) throw new ApiError(HttpStatus.NOT_FOUND, 'USER_NOT_FOUND', 'User not found');
    return { settings: user.settings, locale: user.locale };
  }

  async updateSettings(userId: string, dto: UpdateSettingsDto) {
    const user = await this.prisma.user.update({
      where: { id: userId },
      data: {
        settings: dto.settings as Prisma.InputJsonValue,
        ...(dto.locale !== undefined ? { locale: dto.locale } : {}),
      },
      select: { settings: true, locale: true },
    });
    return user;
  }

  async publicProfile(id: string) {
    const user = await this.prisma.user.findUnique({ where: { id } });
    if (!user) throw new ApiError(HttpStatus.NOT_FOUND, 'USER_NOT_FOUND', 'User not found');
    return toPublicProfile(user);
  }

  async search(query: SearchUsersDto): Promise<Paginated<ReturnType<typeof toPublicProfile>>> {
    const limit = query.limit ?? 20;
    const rows = await this.prisma.user.findMany({
      where: query.q
        ? {
            OR: [
              { displayName: { contains: query.q, mode: 'insensitive' } },
              { email: { contains: query.q, mode: 'insensitive' } },
            ],
          }
        : {},
      take: limit + 1,
      ...(query.cursor ? { cursor: { id: query.cursor }, skip: 1 } : {}),
      orderBy: [{ displayName: 'asc' }, { id: 'asc' }],
    });
    return paginate(rows.map(toPublicProfile), limit);
  }
}
