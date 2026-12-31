class Lesson {
  final String id;
  final String title;
  final String description;
  final bool isLocked;
  final bool isCompleted;
  final int xpReward;

  const Lesson({
    required this.id,
    required this.title,
    required this.description,
    this.isLocked = false,
    this.isCompleted = false,
    this.xpReward = 50,
  });
}

class Course {
  final String id;

  /// Stable URL slug used by the `/courses/:slug/...` endpoints.
  final String slug;
  final String title;
  final String subtitle;
  final String category;
  final String thumbnail;
  final int lessonCount;
  final double progress;
  final bool isLocked;
  final String unlockRequirement;
  final List<Lesson> lessons;

  const Course({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.thumbnail,
    required this.lessonCount,
    this.slug = '',
    this.progress = 0.0,
    this.isLocked = false,
    this.unlockRequirement = '',
    this.lessons = const [],
  });

  /// Slug for curriculum endpoints, falling back to id for legacy payloads.
  String get slugOrId => slug.isNotEmpty ? slug : id;

  /// Progress as a 0..1 fraction. Returns 0 for courses without a known
  /// lesson count instead of throwing from clamp(1, 0).
  double get completionPercent {
    if (lessonCount <= 0) return 0;
    return (progress / lessonCount).clamp(0.0, 1.0).toDouble();
  }
}
