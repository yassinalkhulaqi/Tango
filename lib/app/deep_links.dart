/// Maps external links to in-app locations.
///
/// Accepted shapes:
///   tangocodebro://courses/abc        (custom scheme, host = first segment)
///   https://codebro.app/courses/abc   (universal/app link)
///   /courses/abc                      (already an in-app path)
///
/// Only known top-level sections are accepted, so a crafted link can never
/// navigate somewhere the router does not define.
class DeepLinkParser {
  const DeepLinkParser._();

  static const String scheme = 'tangocodebro';
  static const Set<String> webHosts = {'codebro.app', 'app.codebro.app'};
  static const Set<String> sections = {
    'courses',
    'lesson',
    'profile',
    'leaderboard',
    'notifications',
    'notification-preferences',
    'achievements',
    'social',
    'quiz',
    'search',
    'review',
    'playground',
  };

  /// Returns the in-app location for an external link, or null when the URI
  /// is already a plain path or is not a recognized deep link.
  static String? normalize(Uri uri) {
    if (uri.scheme.isEmpty) return null;
    final List<String> segments;
    if (uri.scheme == scheme) {
      segments = [if (uri.host.isNotEmpty) uri.host, ...uri.pathSegments];
    } else if ((uri.scheme == 'https' || uri.scheme == 'http') &&
        webHosts.contains(uri.host)) {
      segments = uri.pathSegments;
    } else {
      return null;
    }
    return fromSegments(segments);
  }

  static String? fromString(String link) {
    final trimmed = link.trim();
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    return uri == null ? null : normalize(uri);
  }

  static String? fromSegments(List<String> segments) {
    final usable = segments.where((segment) => segment.isNotEmpty).toList();
    if (usable.isEmpty) return null;
    final section = usable.first;
    if (!sections.contains(section)) return null;
    // Keep at most one identifier segment (`/lesson/:id`), and only safe ones.
    final rest = usable.skip(1).take(1).map(Uri.encodeComponent).toList();
    return rest.isEmpty ? '/$section' : '/$section/${rest.first}';
  }
}
