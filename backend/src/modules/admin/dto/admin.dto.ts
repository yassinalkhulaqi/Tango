import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsIn, IsInt, IsOptional, IsString, Max, MaxLength, Min, MinLength } from 'class-validator';
import { PaginationQueryDto } from '../../../common/pagination';

export class SuspendUserDto {
  @ApiProperty({ minLength: 3, maxLength: 500 })
  @IsString()
  @MinLength(3)
  @MaxLength(500)
  reason: string;

  @ApiPropertyOptional({
    description: 'Suspension length in hours; omit for an indefinite suspension',
    minimum: 1,
    maximum: 8760,
  })
  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(24 * 365)
  durationHours?: number;
}

export class ListAdminUsersDto extends PaginationQueryDto {
  @ApiPropertyOptional({ enum: ['all', 'suspended', 'active'], default: 'all' })
  @IsOptional()
  @IsIn(['all', 'suspended', 'active'])
  status?: 'all' | 'suspended' | 'active';
}
