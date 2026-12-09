import 'package:flutter/foundation.dart';

/// Pure-Dart discriminated union representing either a failure [Left] or success [Right].
@immutable
sealed class Either<L, R> {
  const Either();

  bool get isLeft => this is Left<L, R>;
  bool get isRight => this is Right<L, R>;

  T fold<T>(T Function(L left) onLeft, T Function(R right) onRight) {
    return switch (this) {
      Left(:final value) => onLeft(value),
      Right(:final value) => onRight(value),
    };
  }

  Either<L, T> map<T>(T Function(R right) transform) {
    return switch (this) {
      Left(:final value) => Left<L, T>(value),
      Right(:final value) => Right<L, T>(transform(value)),
    };
  }
}

final class Left<L, R> extends Either<L, R> {
  const Left(this.value);
  final L value;
}

final class Right<L, R> extends Either<L, R> {
  const Right(this.value);
  final R value;
}

/// Marker type for void-returning [Either] results.
@immutable
final class Unit {
  const Unit();
}

const Unit unit = Unit();
