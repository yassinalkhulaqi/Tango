import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  Post,
  Query,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { AuthUser } from '../../common/types';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { AnswerReviewDto, ReviewQueryDto } from './dto/review.dto';
import { ReviewService } from './review.service';

@ApiTags('review')
@ApiBearerAuth()
@Controller('review')
export class ReviewController {
  constructor(private readonly review: ReviewService) {}

  @Get()
  @ApiOperation({ summary: 'Questions due for review' })
  async due(@CurrentUser() user: AuthUser, @Query() query: ReviewQueryDto) {
    return this.review.due(user.id, query);
  }

  @Get('stats')
  @ApiOperation({ summary: 'Due and total review counts' })
  async stats(@CurrentUser() user: AuthUser) {
    return { data: await this.review.stats(user.id) };
  }

  @Post(':id/answer')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Record a review answer and reschedule the item' })
  async answer(
    @CurrentUser() user: AuthUser,
    @Param('id') id: string,
    @Body() dto: AnswerReviewDto,
  ) {
    return { data: await this.review.answer(user.id, id, dto) };
  }
}
