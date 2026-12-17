import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/offline_repository.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/providers.dart';
import 'social_dto.dart';

class SocialRepository {
  SocialRepository(this._api);

  final ApiClient _api;
  final OfflineListStore<SocialPost> _posts = OfflineListStore<SocialPost>();
  final OfflineListStore<Friend> _friends = OfflineListStore<Friend>();

  Future<List<SocialPost>> fetchPosts() {
    return _posts.fetch('posts', () async {
      final body = await _api.get('/social/posts');
      final raw = body['data'];
      if (raw is! List) return const <SocialPost>[];
      return raw
          .whereType<Map>()
          .map((row) => SocialPost.fromJson(Map<String, dynamic>.from(row)))
          .toList();
    });
  }

  Future<List<Friend>> fetchFriends() {
    return _friends.fetch('friends', () async {
      final body = await _api.get('/social/friends');
      final raw = body['data'];
      if (raw is! List) return const <Friend>[];
      return raw
          .whereType<Map>()
          .map((row) => Friend.fromJson(Map<String, dynamic>.from(row)))
          .toList();
    });
  }

  Future<bool> toggleLike(String postId, bool liked) async {
    try {
      if (liked) {
        await _api.delete('/social/posts/$postId/like');
      } else {
        await _api.post('/social/posts/$postId/like');
      }
      _posts.invalidate('posts');
      return true;
    } on Object {
      return false;
    }
  }

  Future<bool> sendFriendRequest(String userId) async {
    try {
      await _api.post('/social/friend-requests', data: {'receiverId': userId});
      _friends.invalidate('friends');
      return true;
    } on Object {
      return false;
    }
  }

  Future<bool> blockUser(String userId) async {
    try {
      await _api.post('/social/blocks', data: {'userId': userId});
      invalidate();
      return true;
    } on Object {
      return false;
    }
  }

  Future<bool> unblockUser(String userId) async {
    try {
      await _api.delete('/social/blocks/$userId');
      invalidate();
      return true;
    } on Object {
      return false;
    }
  }

  Future<bool> report({
    required String targetType,
    required String targetId,
    required String reason,
    String? details,
  }) async {
    try {
      await _api.post(
        '/social/reports',
        data: {
          'targetType': targetType,
          'targetId': targetId,
          'reason': reason,
          if (details != null && details.isNotEmpty) 'details': details,
        },
      );
      return true;
    } on Object {
      return false;
    }
  }

  void invalidate() {
    _posts.invalidate('posts');
    _friends.invalidate('friends');
  }
}

final socialRepositoryProvider = Provider<SocialRepository>((ref) {
  return SocialRepository(ref.watch(apiClientProvider));
});

final socialPostsProvider = FutureProvider<List<SocialPost>>((ref) async {
  return ref.watch(socialRepositoryProvider).fetchPosts();
});

final socialFriendsProvider = FutureProvider<List<Friend>>((ref) async {
  return ref.watch(socialRepositoryProvider).fetchFriends();
});
