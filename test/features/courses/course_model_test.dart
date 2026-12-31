import 'package:flutter_test/flutter_test.dart';
import 'package:tango/features/courses/domain/course_model.dart';

void main() {
  Course courseWith({required int lessonCount, double progress = 0}) {
    return Course(
      id: 'c1',
      title: 'T',
      subtitle: 'S',
      category: 'Mobile',
      thumbnail: 'flutter',
      lessonCount: lessonCount,
      progress: progress,
    );
  }

  test('completionPercent is safe when the lesson count is zero', () {
    final course = courseWith(lessonCount: 0);
    expect(course.completionPercent, 0);
  });

  test('completionPercent clamps to the 0..1 range', () {
    expect(courseWith(lessonCount: 4, progress: 2).completionPercent, 0.5);
    expect(courseWith(lessonCount: 4, progress: 99).completionPercent, 1);
  });
}
