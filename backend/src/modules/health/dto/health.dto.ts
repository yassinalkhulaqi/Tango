import { ApiProperty } from '@nestjs/swagger';

export class HealthResponseDto {
  @ApiProperty({ enum: ['ok', 'degraded'] })
  status!: 'ok' | 'degraded';

  @ApiProperty()
  database!: boolean;

  @ApiProperty()
  redis!: boolean;

  @ApiProperty()
  uptimeSeconds!: number;

  @ApiProperty()
  timestamp!: string;
}

export class LivenessResponseDto {
  @ApiProperty({ enum: ['ok'] })
  status!: 'ok';

  @ApiProperty()
  uptimeSeconds!: number;

  @ApiProperty()
  timestamp!: string;
}
