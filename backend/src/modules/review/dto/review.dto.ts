import { ApiProperty } from '@nestjs/swagger';
import { IsBoolean } from 'class-validator';
import { PaginationQueryDto } from '../../../common/pagination';

export class ReviewQueryDto extends PaginationQueryDto {}

export class AnswerReviewDto {
  @ApiProperty({ description: 'Whether the review answer was correct' })
  @IsBoolean()
  correct: boolean;
}
