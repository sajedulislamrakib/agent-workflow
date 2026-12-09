import 'package:flutter/foundation.dart';

/// Typed domain failure hierarchy mapped from Dio, filesystem, and parse errors
/// inside the `data/` layer.
@immutable
sealed class Failure {
  const Failure({required this.message, this.code});

  final String message;
  final String? code;
}

final class NetworkFailure extends Failure {
  const NetworkFailure({required super.message, super.code});
}

final class TimeoutFailure extends Failure {
  const TimeoutFailure({required super.message, super.code});
}

final class ServerFailure extends Failure {
  const ServerFailure({
    required super.message,
    super.code,
    this.statusCode,
  });

  final int? statusCode;
}

final class CancelledFailure extends Failure {
  const CancelledFailure({super.message = 'Request cancelled by user', super.code});
}

final class ParseFailure extends Failure {
  const ParseFailure({required super.message, super.code});
}

final class WorkspaceIoFailure extends Failure {
  const WorkspaceIoFailure({required super.message, super.code});
}
