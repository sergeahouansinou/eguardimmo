import 'dart:async';

import '../services/api_exception.dart';

/// Première cause d'un `.wait` en échec : un refus de l'API de préférence.
AsyncError? parallelCause(Object? errors) {
  final all = switch (errors) {
    final List<AsyncError?> list => list,
    (final AsyncError? a, final AsyncError? b) => [a, b],
    (final AsyncError? a, final AsyncError? b, final AsyncError? c) => [
      a,
      b,
      c,
    ],
    (
      final AsyncError? a,
      final AsyncError? b,
      final AsyncError? c,
      final AsyncError? d,
    ) =>
      [a, b, c, d],
    (
      final AsyncError? a,
      final AsyncError? b,
      final AsyncError? c,
      final AsyncError? d,
      final AsyncError? e,
    ) =>
      [a, b, c, d, e],
    (
      final AsyncError? a,
      final AsyncError? b,
      final AsyncError? c,
      final AsyncError? d,
      final AsyncError? e,
      final AsyncError? f,
    ) =>
      [a, b, c, d, e, f],
    (
      final AsyncError? a,
      final AsyncError? b,
      final AsyncError? c,
      final AsyncError? d,
      final AsyncError? e,
      final AsyncError? f,
      final AsyncError? g,
    ) =>
      [a, b, c, d, e, f, g],
    (
      final AsyncError? a,
      final AsyncError? b,
      final AsyncError? c,
      final AsyncError? d,
      final AsyncError? e,
      final AsyncError? f,
      final AsyncError? g,
      final AsyncError? h,
    ) =>
      [a, b, c, d, e, f, g, h],
    (
      final AsyncError? a,
      final AsyncError? b,
      final AsyncError? c,
      final AsyncError? d,
      final AsyncError? e,
      final AsyncError? f,
      final AsyncError? g,
      final AsyncError? h,
      final AsyncError? i,
    ) =>
      [a, b, c, d, e, f, g, h, i],
    _ => const <AsyncError?>[],
  }.nonNulls.toList();
  return all.where((e) => e.error is ApiException).firstOrNull ??
      all.firstOrNull;
}
