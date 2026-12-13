import { Controller, Get, Header, Headers } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { ApiOperation, ApiTags } from '@nestjs/swagger';
import { ApiError } from '../../common/api-error';
import { Public } from '../../common/decorators/public.decorator';
import { MetricsService } from './metrics.service';

@ApiTags('metrics')
@Controller('metrics')
export class MetricsController {
  constructor(
    private readonly metrics: MetricsService,
    private readonly config: ConfigService,
  ) {}

  @Public()
  @Get()
  @Header('Content-Type', 'text/plain; version=0.0.4; charset=utf-8')
  @Header('Cache-Control', 'no-store')
  @ApiOperation({ summary: 'Prometheus metrics (optionally bearer-protected)' })
  render(@Headers('authorization') authorization?: string): string {
    const token = this.config.get<string>('METRICS_TOKEN');
    if (token && authorization !== `Bearer ${token}`) {
      throw new ApiError(401, 'UNAUTHENTICATED', 'Metrics token is required');
    }
    return this.metrics.render();
  }
}
