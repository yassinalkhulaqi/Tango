import { Controller, Get, HttpStatus, Res } from '@nestjs/common';
import { ApiOperation, ApiTags } from '@nestjs/swagger';
import { Response } from 'express';
import { Public } from '../../common/decorators/public.decorator';
import { HealthService } from './health.service';

@ApiTags('health')
@Controller('health')
export class HealthController {
  constructor(private readonly health: HealthService) {}

  @Public()
  @Get()
  @ApiOperation({ summary: 'Full dependency health snapshot' })
  async check() {
    return { data: await this.health.check() };
  }

  @Public()
  @Get('live')
  @ApiOperation({ summary: 'Liveness probe: the process is serving requests' })
  live() {
    return { data: this.health.live() };
  }

  @Public()
  @Get('ready')
  @ApiOperation({ summary: 'Readiness probe: the database is reachable' })
  async ready(@Res({ passthrough: true }) res: Response) {
    const { ready, details } = await this.health.ready();
    res.status(ready ? HttpStatus.OK : HttpStatus.SERVICE_UNAVAILABLE);
    return { data: details };
  }
}
