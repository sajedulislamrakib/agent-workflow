import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/features/workspace/data/remote_workspace_repository.dart';
import 'package:wafa_architect_ai/features/workspace/domain/workspace_models.dart';

class _MockWorkspaceAdapter implements HttpClientAdapter {
  _MockWorkspaceAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }
}

void main() {
  test('RemoteWorkspaceRepository parses /api/workspaces and reads file content',
      () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3333'));
    dio.httpClientAdapter = _MockWorkspaceAdapter((options) async {
      if (options.path == '/api/workspaces') {
        return ResponseBody.fromString(
          '''
{
  "projects": [
    {
      "name": "wafa-tech-lab-portal",
      "files": [
        "package.json",
        "src/app/layout.tsx",
        "src/app/page.tsx",
        "src/components/Navbar.tsx"
      ]
    }
  ]
}
''',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      }
      if (options.path == '/api/workspaces/wafa-tech-lab-portal/file' &&
          options.queryParameters['path'] == 'src/app/page.tsx') {
        return ResponseBody.fromString(
          '{"content":"export default function HomePage() { return null; }"}',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      }
      return ResponseBody.fromString('{"error":"Not found"}', 404);
    });

    final repo = RemoteWorkspaceRepository(dio: dio);
    final projects = await repo.loadWorkspaces();

    expect(projects.length, 1);
    final project = projects.first;
    expect(project.name, 'wafa-tech-lab-portal');
    expect(project.stack, contains('Next.js'));
    expect(
      WorkspaceTreeUtils.findFileByPath(project.files, 'src/app/page.tsx'),
      isNotNull,
    );

    final content = await repo.readFileContent(project, 'src/app/page.tsx');
    expect(content, 'export default function HomePage() { return null; }');
  });
}
