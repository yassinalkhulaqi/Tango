import { Module } from '@nestjs/common';
import { CoursesController } from './courses.controller';
import { LessonsController } from './lessons.controller';
import { CoursesService } from './courses.service';

@Module({
  controllers: [CoursesController, LessonsController],
  providers: [CoursesService],
  exports: [CoursesService],
})
export class CoursesModule {}
