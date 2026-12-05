import { Controller, Get, Param } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { CoursesService } from './courses.service';

@ApiTags('courses')
@ApiBearerAuth()
@Controller('lessons')
export class LessonsController {
  constructor(private readonly courses: CoursesService) {}

  @Get(':id')
  @ApiOperation({ summary: 'Get one lesson by id' })
  async lesson(@Param('id') id: string) {
    return { data: await this.courses.findLesson(id) };
  }
}
