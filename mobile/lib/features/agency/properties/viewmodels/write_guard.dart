import 'package:flutter/foundation.dart';

import '../../../../core/services/api_exception.dart';
import '../../../../core/services/app_logger.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/api_error_text.dart';

sealed class const WriteOutcome();

final class const WriteSaved() extends WriteOutcome;

final class const WriteSkipped() extends WriteOutcome;

final class const WriteRejected(
  final String message, {
  final int? status,
  final String? code,
  final Map<String, List<String>> fieldErrors = const {},
}) extends WriteOutcome {
  bool get isConflict => status == 409;
  bool get isVersionConflict =>
      code == 'property_version_conflict' || code == 'unit_version_conflict';
}

abstract final class PropertiesErrors() {
  static String of(ApiException error) => switch (error.code) {
    'property_has_active_units' => 'Ce bien a encore des lots actifs. Archivez d’abord ses lots, puis recommencez.',
    'unit_has_active_annexes' => 'Ce lot a encore des annexes actives. Archivez d’abord ses annexes, puis recommencez.',
    'house_single_unit' => 'Une maison n’a qu’un seul lot principal actif. Archivez l’autre lot, ou créez une annexe.',
    'property_archived' => 'Ce bien est archivé : restaurez-le avant d’y ajouter ou d’y restaurer un lot.',
    'unit_archived' => 'Le lot parent est archivé : restaurez-le d’abord.',
    'unit_reference_taken' => 'Cette référence est déjà utilisée par un autre lot de ce bien, même archivé.',
    'property_version_conflict' || 'unit_version_conflict' => 'Cette fiche a été modifiée entre-temps. Rechargez-la, puis refaites votre modification.',
    'ownership_share_exceeded' =>
      'Les parts de cette nature dépasseraient 100 % sur la période.',
    'ownership_overlap' => 'Ce contact a déjà une part de cette nature sur une période qui recoupe celle-ci.',
    'ownership_closed' => 'Cette ligne de propriété est déjà clôturée.',
    'ownership_period_invalid' =>
      'La date de fin doit être postérieure à la date de début.',
    'owner_anonymized' =>
      'Ce contact est anonymisé : il ne peut pas être propriétaire.',
    'property_contact_exists' =>
      'Ce contact est déjà lié à ce bien (ou à ce lot).',
    'property_contact_party_anonymized' =>
      'Ce contact est anonymisé : il ne peut pas être rattaché.',
    'unit_photo_invalid' =>
      'Seules les images JPEG, PNG et WebP sont acceptées.',
    'unit_photos_limit' =>
      'Ce lot a déjà 12 photos : supprimez-en une avant d’en ajouter.',
    'unit_photos_order_invalid' =>
      'La liste des photos a changé : rechargez-la avant de réordonner.',
    'role_forbidden' => 'Votre rôle ne permet pas cette action.',
    _ => ApiErrorText.of(error),
  };
}

class WriteGuard({final AppLogger logger = const AppLogger()}) {
  bool _busy = false;

  bool get busy => _busy;

  Future<WriteOutcome> run(
    Future<void> Function() send, {
    required VoidCallback onChange,
  }) async {
    if (_busy) return const WriteSkipped();
    _busy = true;
    onChange();
    try {
      await send();
      return const WriteSaved();
    } on ApiException catch (error) {
      return WriteRejected(
        PropertiesErrors.of(error),
        status: error.statusCode,
        code: error.code,
        fieldErrors: error.fieldErrors,
      );
    } on Exception catch (error, stack) {
      logger.error('Écriture impossible', error: error, stack: stack);
      return const WriteRejected(AsyncViewModel.genericFailure);
    } finally {
      _busy = false;
      onChange();
    }
  }
}

mixin GuardedWrites<T> on AsyncViewModel<T> {
  late final WriteGuard _guard = WriteGuard(logger: logger);

  bool get busy => _guard.busy;

  @protected
  Future<WriteOutcome> guarded(
    Future<void> Function() send, {
    bool reload = true,
  }) async {
    final outcome = await _guard.run(send, onChange: notifySafely);
    final conflict = outcome is WriteRejected && outcome.isConflict;
    if (reload && (outcome is WriteSaved || conflict)) await load();
    return outcome;
  }
}
