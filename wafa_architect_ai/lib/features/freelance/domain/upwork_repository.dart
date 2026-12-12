import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import 'upwork_job_models.dart';

/// Upwork integration contract (`/api/integrations/upwork*`).
abstract class UpworkRepository {
  /// Whether an Upwork connection exists on the backend.
  Future<Either<Failure, bool>> isConnected();

  /// Saves an Upwork API key on the backend (never echoed back).
  Future<Either<Failure, Unit>> saveApiKey(String apiKey);

  /// Searches matching jobs. Backend returns an honest 502 until the keyed
  /// GraphQL search lands — callers must not fabricate listings.
  Future<Either<Failure, List<UpworkJob>>> searchJobs(String query);

  /// Jobs parsed from Gmail saved-search alerts (V2). Honest 502-shaped
  /// failure when Google is not connected — callers isolate per-source.
  Future<Either<Failure, List<UpworkJob>>> searchAlertJobs();

  /// Returns the AI prompt scaffold for drafting a cover letter.
  Future<Either<Failure, String>> coverLetterPrompt(UpworkJob job);
}
