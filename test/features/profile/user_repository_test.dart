import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/network/api_client.dart';
import 'package:tango/features/profile/data/user_repository.dart';

class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter({this.body = '{"data":{}}'});

  final String body;
  final List<RequestOptions> requests = <RequestOptions>[];
  final List<List<int>> bodies = <List<int>>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    bodies.add(
      requestStream == null
          ? const <int>[]
          : (await requestStream.expand((chunk) => chunk).toList()),
    );
    return ResponseBody.fromString(
      body,
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  ({UserRepository repository, _RecordingAdapter adapter}) build(String body) {
    final adapter = _RecordingAdapter(body: body);
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
      ..httpClientAdapter = adapter;
    final api = ApiClient(baseUrl: 'https://api.test/api/v1', dio: dio);
    return (repository: UserRepository(api), adapter: adapter);
  }

  test('uploads an avatar as multipart and parses the profile', () async {
    final built = build(
      '{"data":{"id":"u1","displayName":"Dev","avatarUrl":"/api/v1/media/avatars/u1-a.png"}}',
    );

    final profile = await built.repository.uploadAvatar(
      bytes: const [1, 2, 3, 4],
      filename: 'avatar.png',
    );

    final request = built.adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/users/me/avatar');
    expect(
      request.headers[Headers.contentTypeHeader]?.toString() ?? '',
      contains('multipart/form-data'),
    );
    final wireBody = latin1.decode(built.adapter.bodies.single);
    expect(wireBody, contains('name="file"'));
    expect(wireBody, contains('filename="avatar.png"'));
    expect(profile.avatarUrl, '/api/v1/media/avatars/u1-a.png');
    expect(profile.displayName, 'Dev');
  });

  test('falls back to a fetch when the upload response has no data', () async {
    final built = build('{"data":null}');
    final profile = await built.repository.uploadAvatar(
      bytes: const [1],
      filename: 'a.png',
    );
    expect(built.adapter.requests, hasLength(2));
    expect(built.adapter.requests.last.path, '/users/me');
    expect(profile.id, '');
  });
}
