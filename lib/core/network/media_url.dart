/// Resolves a server-relative media URL (e.g. `/api/v1/media/avatars/x.png`)
/// against the configured API base URL. Absolute URLs pass through unchanged.
String? absoluteMediaUrl(String baseUrl, String? url) {
  if (url == null || url.isEmpty) return url;
  final parsed = Uri.tryParse(url);
  if (parsed == null || parsed.hasScheme) return url;
  final base = Uri.tryParse(baseUrl);
  if (base == null || !base.hasScheme) return url;
  return base
      .replace(path: parsed.path, query: parsed.hasQuery ? parsed.query : null)
      .toString();
}
