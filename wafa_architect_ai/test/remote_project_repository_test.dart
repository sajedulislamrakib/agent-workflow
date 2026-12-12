import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/features/workspace/data/remote_project_repository.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;
  RequestOptions? lastRequest;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    lastRequest = options;
    return handler(options);
  }
}

ResponseBody _json(String body, [int status = 200]) => ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

void main() {
  late Dio dio;
  late _FakeAdapter adapter;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'http://localhost:3333'));
    adapter = _FakeAdapter((options) async {
      switch (options.path) {
        case '/api/project/open':
          return _json(
            '{"activeProjectPath":"/Users/me/proj","files":["pubspec.yaml","lib/main.dart"]}',
          );
        case '/api/project/tree':
          return _json(
            '{"activeProjectPath":"/Users/me/proj","files":["pubspec.yaml","lib/main.dart"]}',
          );
        case '/api/project/file':
          return _json('{"content":"void main() {}"}');
        case '/api/project/backend-info':
          return _json(
            '{"activeProjectPath":"/Users/me/proj","detectedBackends":[{"type":"supabase","framework":"Supabase","endpoint":"https://x.supabase.co","envKeysFound":["SUPABASE_URL"],"hasLiveReadAccess":true}]}',
          );
        default:
          return _json('{"error":"not found"}', 404);
      }
    });
    dio.httpClientAdapter = adapter;
  });

  test('openProject posts sessionId, projectPath, createIfMissing', () async {
    final repo = RemoteProjectRepository(dio: dio);
    final result = await repo.openProject(
      sessionId: 'sess-1',
      projectPath: '/Users/me/proj',
      createIfMissing: true,
    );

    expect(result.isRight, isTrue);
    final tree = result.fold((_) => null, (t) => t)!;
    expect(tree.activeProjectPath, '/Users/me/proj');
    expect(tree.files, contains('lib/main.dart'));

    final body = adapter.lastRequest!.data as Map<String, dynamic>;
    expect(body['sessionId'], 'sess-1');
    expect(body['projectPath'], '/Users/me/proj');
    expect(body['createIfMissing'], isTrue);
  });

  test('loadProjectTree sends root query parameter', () async {
    final repo = RemoteProjectRepository(dio: dio);
    final result = await repo.loadProjectTree('/Users/me/proj');
    expect(result.isRight, isTrue);
    expect(adapter.lastRequest!.queryParameters['root'], '/Users/me/proj');
  });

  test('readProjectFile reads content with root + path query', () async {
    final repo = RemoteProjectRepository(dio: dio);
    final result = await repo.readProjectFile('/Users/me/proj', 'lib/main.dart');
    expect(result.fold((_) => null, (c) => c), 'void main() {}');
    expect(adapter.lastRequest!.queryParameters['root'], '/Users/me/proj');
    expect(adapter.lastRequest!.queryParameters['path'], 'lib/main.dart');
  });

  test('readProjectFile rejects path traversal without an HTTP call', () async {
    final repo = RemoteProjectRepository(dio: dio);
    adapter.lastRequest = null;

    for (final unsafe in ['../etc/passwd', '/etc/passwd', 'lib/../../secret']) {
      final result = await repo.readProjectFile('/Users/me/proj', unsafe);
      expect(result.isLeft, isTrue, reason: unsafe);
      expect(
        result.fold((f) => f.code, (_) => null),
        'UNSAFE_PATH',
        reason: unsafe,
      );
    }
    expect(adapter.lastRequest, isNull);
  });

  test('loadBackendInfo parses detected backends', () async {
    final repo = RemoteProjectRepository(dio: dio);
    final result = await repo.loadBackendInfo('/Users/me/proj');
    final info = result.fold((_) => null, (i) => i)!;
    expect(info.detectedBackends, hasLength(1));
    expect(info.detectedBackends.first.framework, 'Supabase');
    expect(info.detectedBackends.first.hasLiveReadAccess, isTrue);
    expect(info.detectedBackends.first.label, 'Supabase');
  });
}