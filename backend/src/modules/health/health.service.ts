import { Injectable } from '@nestjs/common';
import {
  HealthResponseDto,
  LivenessResponseDto,
} from './dto/health.dto';
import { PrismaService } from '../../prisma/prisma.service';
import { RedisService } from '../../redis/redis.service';

@Injectable()
export class HealthService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly redis: RedisService,
  ) {}

  live(): LivenessResponseDto {
    return {
      status: 'ok',
      uptimeSeconds: Math.round(process.uptime()),
      timestamp: new Date().toISOString(),
    };
  }

  async databaseReachable(): Promise<boolean> {
    try {
      await this.prisma.$queryRaw`SELECT 1`;
      return true;
    } catch {
      return false;
    }
  }

  async check(): Promise<HealthResponseDto> {
    const database = await this.databaseReachable();
    const redis = Boolean(await this.redis.ping().catch(() => false));
    return {
      status: database && redis ? 'ok' : 'degraded',
      database,
      redis,
      uptimeSeconds: Math.round(process.uptime()),
      timestamp: new Date().toISOString(),
    };
  }

  /**
   * Readiness gates on the database only: Redis is an optional accelerator and
   * the API degrades to PostgreSQL when it is unavailable.
   */
  async ready(): Promise<{ ready: boolean; details: HealthResponseDto }> {
    const details = await this.check();
    return { ready: details.database, details };
  }
}
