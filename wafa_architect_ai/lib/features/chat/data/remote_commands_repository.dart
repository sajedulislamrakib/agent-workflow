import 'package:dio/dio.dart';

import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/cancel_token_binder.dart';
import '../../../core/network/dio_failure_mapper.dart';
import '../../engine/domain/agent_repository.dart';
import '../domain/commands_repository.dart';
import '../domain/composer_models.dart';

/// `Dio`-backed [CommandsRepository] for `GET /api/commands` (spec §2.8).
/// On any transport/parse failure the caller falls back to
/// [kBundledSlashCommands] so the palette works offline.
class RemoteCommandsRepository implements CommandsRepository {
  RemoteCommandsRepository({required this._dio});

  final Dio _dio;

  @override
  Future<Either<Failure, List<SlashCommandItem>>> fetchCommands({
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.commands,
        cancelToken: bindCancelToken(
          cancelToken,
          reason: 'Commands fetch stopped',
        ),
      );
      final body = response.data;
      final raw = body is Map<String, dynamic>
          ? body[ApiEndpoints.keyCommands]
          : null;
      final items = <SlashCommandItem>[];
      if (raw is List) {
        for (final entry in raw) {
          if (entry is Map<String, dynamic>) {
            final command = entry[ApiEndpoints.keyCommandName] as String?;
            if (command == null || command.isEmpty) continue;
            items.add(
              SlashCommandItem(
                command: command,
                role: entry[ApiEndpoints.keyCommandRole] as String? ?? '',
                label: entry[ApiEndpoints.keyCommandLabel] as String? ?? command,
                description:
                    entry[ApiEndpoints.keyDescription] as String? ?? '',
                preferredTier:
                    entry[ApiEndpoints.keyPreferredTier] as String? ?? 'coding',
              ),
            );
          }
        }
      }
      if (items.isEmpty) {
        return const Left(
          ParseFailure(message: 'Empty command catalog', code: 'COMMANDS_EMPTY'),
        );
      }
      return Right(items);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'COMMANDS_FETCH'));
    }
  }
}
