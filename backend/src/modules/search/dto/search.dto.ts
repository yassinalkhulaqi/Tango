import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Transform } from 'class-transformer';
import { IsIn, IsOptional, IsString, MaxLength, MinLength } from 'class-validator';
import { PaginationQueryDto } from '../../../common/pagination';

export const SEARCH_TYPES = ['courses', 'lessons', 'users'] as const;
export type SearchType = (typeof SEARCH_TYPES)[number];

export class SearchQueryDto extends PaginationQueryDto {
  @ApiProperty({ minLength: 2, maxLength: 60 })
  @IsString()
  @MinLength(2)
  @MaxLength(60)
  q: string;

  @ApiPropertyOptional({
    enum: SEARCH_TYPES,
    isArray: true,
    description: 'Restrict to some sections (comma separated or repeated)',
  })
  @IsOptional()
  @Transform(({ value }) =>
    value === undefined
      ? undefined
      : Array.isArray(value)
        ? value
        : String(value)
            .split(',')
            .map((entry) => entry.trim())
            .filter(Boolean),
  )
  @IsIn(SEARCH_TYPES, { each: true })
  types?: SearchType[];
}
