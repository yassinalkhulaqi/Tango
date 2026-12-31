import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/providers.dart';

class UserProfile {
  const UserProfile({
    required this.id,
    required this.displayName,
    this.email,
    this.avatarUrl,
    this.bio,
    this.xp = 0,
    this.level = 1,
    this.streakCount = 0,
    this.longestStreak = 0,
    this.role = 'USER',
  });

  final String id;
  final String displayName;
  final String? email;
  final String? avatarUrl;
  final String? bio;
  final int xp;
  final int level;
  final int streakCount;
  final int longestStreak;
  final String role;

  bool get canModerate => role == 'ADMIN' || role == 'MODERATOR';
  bool get isAdmin => role == 'ADMIN';

  /// Up to two initials, used when the user has no avatar image.
  String get initials {
    final words = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2);
    if (words.isEmpty) return '?';
    return words.map((word) => word[0].toUpperCase()).join();
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    int asInt(Object? value) =>
        value is num ? value.toInt() : int.tryParse('$value') ?? 0;
    return UserProfile(
      id: '${json['id'] ?? ''}',
      displayName: '${json['displayName'] ?? json['name'] ?? 'Learner'}',
      email: json['email'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      bio: json['bio'] as String?,
      xp: asInt(json['xp']),
      level: asInt(json['level']) == 0 ? 1 : asInt(json['level']),
      streakCount: asInt(json['streakCount']),
      longestStreak: asInt(json['longestStreak']),
      role: '${json['role'] ?? 'USER'}',
    );
  }
}

class UserRepository {
  UserRepository(this._api);

  final ApiClient _api;

  Future<UserProfile> fetchMe() async {
    final body = await _api.get('/users/me');
    final data = body['data'];
    if (data is! Map) return const UserProfile(id: '', displayName: 'Learner');
    return UserProfile.fromJson(Map<String, dynamic>.from(data));
  }

  Future<UserProfile> uploadAvatar({
    required List<int> bytes,
    required String filename,
  }) async {
    final body = await _api.postFile(
      '/users/me/avatar',
      field: 'file',
      bytes: bytes,
      filename: filename,
    );
    final data = body['data'];
    if (data is Map) {
      return UserProfile.fromJson(Map<String, dynamic>.from(data));
    }
    return fetchMe();
  }
}

final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepository(ref.watch(apiClientProvider));
});

final meProvider = FutureProvider<UserProfile>((ref) {
  return ref.watch(userRepositoryProvider).fetchMe();
});
