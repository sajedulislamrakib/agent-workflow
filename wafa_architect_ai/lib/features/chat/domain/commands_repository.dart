import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import '../../engine/domain/agent_repository.dart';
import 'composer_models.dart';

/// Slash-command catalog contract (`GET /api/commands`, spec §2.8).
abstract interface class CommandsRepository {
  Future<Either<Failure, List<SlashCommandItem>>> fetchCommands({
    AgentCancellationToken? cancelToken,
  });
}
