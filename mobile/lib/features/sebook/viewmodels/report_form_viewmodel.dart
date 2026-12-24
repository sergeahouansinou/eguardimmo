import 'package:flutter/foundation.dart';

import '../../../core/services/api_exception.dart';
import '../../../core/services/app_logger.dart';
import '../models/listing_report.dart';
import '../services/agencies_service.dart';
import '../services/marketplace_service.dart';

enum ReportOutcome() {
  sent,
  alreadySent,
}

/// Signalement d'une annonce ou, avec [agencies], d'une agence : la cible est
/// alors fixée et `ref` désigne l'agence.
class ReportFormViewModel(
  final MarketplaceService _service,
  final String ref, {
  final AgenciesService? agencies,
  final AppLogger _logger = const AppLogger(),
}) extends ChangeNotifier {
  static const detailsMaxLength = 1000;
  static const _genericFailure =
      'Le signalement n’a pas pu être envoyé. Réessayez dans un instant.';

  late ReportTarget _target = agencies == null
      ? ReportTarget.listing
      : ReportTarget.agency;
  ReportReason? _reason;
  bool _busy = false;
  bool _disposed = false;
  bool _checked = false;
  String _details = '';
  String? _error;
  ReportOutcome? _outcome;

  ReportTarget get target => _target;
  bool get targetFixed => agencies != null;
  ReportReason? get reason => _reason;
  bool get busy => _busy;
  String? get error => _error;
  ReportOutcome? get outcome => _outcome;
  bool get detailsRequired => _reason == ReportReason.other;
  bool get missingReason => _checked && _reason == null;
  bool get missingDetails =>
      _checked && detailsRequired && _details.trim().isEmpty;

  void chooseTarget(ReportTarget target) {
    _target = target;
    notifyListeners();
  }

  void chooseReason(ReportReason reason) {
    _reason = reason;
    notifyListeners();
  }

  void describe(String details) {
    _details = details;
    if (_checked) notifyListeners();
  }

  Future<void> submit() async {
    if (_busy) return;
    _checked = true;
    final reason = _reason;
    if (reason == null || missingDetails) {
      notifyListeners();
      return;
    }
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      final agencies = this.agencies;
      if (agencies == null) {
        await _service.reportListing(
          ref,
          target: _target,
          reason: reason,
          details: _details.trim(),
        );
      } else {
        await agencies.report(ref, reason: reason, details: _details.trim());
      }
      _outcome = ReportOutcome.sent;
    } on ApiException catch (error) {
      if (error.isConflict) {
        _outcome = ReportOutcome.alreadySent;
      } else {
        _error = error.isRateLimited && error.retryAfterSeconds != null
            ? '${error.message} Réessayez dans ${error.retryAfterSeconds} s.'
            : error.message;
      }
    } on Exception catch (error, stack) {
      _logger.error('Signalement impossible', error: error, stack: stack);
      _error = _genericFailure;
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
