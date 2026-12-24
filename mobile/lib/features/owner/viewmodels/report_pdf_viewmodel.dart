import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../../../core/services/api_exception.dart';
import '../../../core/services/app_logger.dart';
import '../../../core/services/file_rejected_exception.dart';
import '../../../core/services/file_sharer.dart';
import '../../../core/state/async_view_model.dart';
import '../../../core/utils/api_error_text.dart';
import '../services/owner_finance_service.dart';

/// Téléchargement du PDF d'un relevé : un seul à la fois, le résultat est
/// rendu à l'écran (fichier remis à la feuille de partage, ou message).
typedef PdfOutcome = ({bool shared, String? error});

class ReportPdfViewModel(
  final OwnerFinanceService _service,
  final FileSharer _sharer, {
  final AppLogger logger = const AppLogger(),
}) extends ChangeNotifier {
  String? _busyId;
  bool _disposed = false;

  bool isBusy(String id) => _busyId == id;

  Future<PdfOutcome> download(String id, String number, {Rect? origin}) async {
    if (_busyId != null) return (shared: false, error: null);
    _busyId = id;
    _notify();
    try {
      final bytes = await _service.reportPdf(id);
      await _sharer.share(
        bytes,
        fileName: 'Releve-$number.pdf',
        mimeType: 'application/pdf',
        origin: origin,
      );
      return (shared: true, error: null);
    } on FileRejectedException catch (failure) {
      return (shared: false, error: failure.message);
    } on ApiException catch (failure) {
      return (shared: false, error: ApiErrorText.of(failure));
    } on Exception catch (failure, stack) {
      logger.error(
        'Téléchargement du relevé impossible',
        error: failure,
        stack: stack,
      );
      return (shared: false, error: AsyncViewModel.genericFailure);
    } finally {
      _busyId = null;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
