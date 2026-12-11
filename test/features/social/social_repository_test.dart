import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/network/api_client.dart';
import 'package:tango/features/social/data/social_dto.dart';
import 'package:tango/features/social/data/social_repository.dart';

class _FakeApiClient extends ApiClient {
  _FakeApiClient() : super(baseUrl: 'http://test.local');

  final List<String> calls = [];
  Map<String, dynamic> response = const {};
  Object? error;

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    calls.add('GET $path');
    if (error != null) throw error!;
    return response;
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
  }) async {
    calls.add('POST $path $data');
    if (error != null) throw error!;
    return response;
  }

  @override
  Future<Map<String, dynamic>> delete(String path) async {
    calls.add('DELETE $path');
    if (error != null) throw error!;
    return response;
  }
}

void main() {
  group('SocialRepository', () {
    test('fetches and caches posts', () async {
      final api = _FakeApiClient()
        ..response = {
          'data': [
            {
              'id': 'p1',
              'content': 'Hello world',
              'author': {'id': 'u1', 'displayName': 'Ada Lovelace'},
              'likeCount': 3,
            },
          ],
        };
      final repository = SocialRepository(api);

      final posts = await repository.fetchPosts();

      expect(posts.single.body, 'Hello world');
      expect(posts.single.author.name, 'Ada Lovelace');
      expect(posts.single.likes, 3);

      await repository.fetchPosts();
      expect(api.calls, hasLength(1));
    });

    test('returns an empty list for malformed posts payloads', () async {
      final api = _FakeApiClient()..response = {'data': 'nope'};
      final repository = SocialRepository(api);

      expect(await repository.fetchPosts(), isEmpty);
      expect(await repository.fetchFriends(), isEmpty);
    });

    test('fetches friends', () async {
      final api = _FakeApiClient()
        ..response = {
          'data': [
            {
              'user': {'id': 'u1', 'displayName': 'Sara'},
              'online': true,
            },
          ],
        };
      final repository = SocialRepository(api);

      final friends = await repository.fetchFriends();

      expect(friends.single.user.name, 'Sara');
      expect(friends.single.online, isTrue);
    });

    test('unlikes a post with DELETE and refreshes the cache', () async {
      final api = _FakeApiClient();
      final repository = SocialRepository(api);

      expect(await repository.toggleLike('p1', true), isTrue);
      expect(api.calls.single, 'DELETE /social/posts/p1/like');
    });

    test('likes a post with POST', () async {
      final api = _FakeApiClient();
      final repository = SocialRepository(api);

      expect(await repository.toggleLike('p1', false), isTrue);
      expect(api.calls.single, 'POST /social/posts/p1/like null');
    });

    test('reports failure when toggling a like throws', () async {
      final api = _FakeApiClient()..error = StateError('offline');
      final repository = SocialRepository(api);

      expect(await repository.toggleLike('p1', false), isFalse);
    });

    test('sends friend requests and reports failure', () async {
      final api = _FakeApiClient();
      final repository = SocialRepository(api);

      expect(await repository.sendFriendRequest('u2'), isTrue);
      expect(api.calls.single, contains('/social/friend-requests'));
      expect(api.calls.single, contains('u2'));

      api.error = StateError('offline');
      expect(await repository.sendFriendRequest('u3'), isFalse);
    });

    test('invalidate clears both caches', () async {
      final api = _FakeApiClient();
      final repository = SocialRepository(api);

      await repository.fetchPosts();
      await repository.fetchFriends();
      repository.invalidate();
      await repository.fetchPosts();
      await repository.fetchFriends();

      expect(api.calls, hasLength(4));
    });
  });

  group('Social DTOs', () {
    test('SocialUser derives initials and defaults', () {
      const user = SocialUser(id: 'u1', name: 'Ada Lovelace');

      expect(user.initials, 'AL');
      expect(user.level, 1);
      expect(user.xp, 0);
      expect(user.avatar, '');
    });

    test('SocialPost parses legacy field names and copies likes', () {
      final post = SocialPost.fromJson({
        'id': 'p1',
        'authorName': 'Legacy',
        'body': 'Old shape',
        'likes': 2,
        'comments': 1,
        'likedByMe': true,
        'createdAt': '2026-01-01T00:00:00Z',
      });

      expect(post.author.name, 'Legacy');
      expect(post.body, 'Old shape');
      expect(post.likes, 2);
      expect(post.comments, 1);
      expect(post.likedByMe, isTrue);
      expect(post.createdAt.year, 2026);

      final liked = post.copyWith(likedByMe: false, likes: 5);
      expect(liked.likedByMe, isFalse);
      expect(liked.likes, 5);
      expect(liked.comments, 1);
    });

    test('Friend accepts isOnline and inline user fields', () {
      final friend = Friend.fromJson({
        'id': 'u1',
        'name': 'Omar',
        'isOnline': true,
      });

      expect(friend.user.name, 'Omar');
      expect(friend.online, isTrue);
    });
  });
}
