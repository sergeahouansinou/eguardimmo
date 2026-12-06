import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../../../core/services/api_exception.dart';
import '../../../core/services/app_logger.dart';
import '../../../core/services/file_rejected_exception.dart';
import '../../../core/services/file_sharer.dart';
import '../../../core/state/async_view_model.dart';
import '../../../core/utils/api_error_text.dart';
import '../models/installment.dart';
import '../services/tenant_rent_service.dart';

/// Téléchargement des PDF d'une échéance : un seul à la fois, l'échec reste
/// affiché jusqu'à la prochaine tentative.
class RentDocumentsViewModel(
  final TenantRentService _service,
  final FileSharer _sharer, {
  final AppLogger logger = const AppLogger(),
}) extends ChangeNotifier {
  String? _busy;
  String? _error;
  bool _disposed = false;

  String? get busy => _busy;
  String? get error => _error;

  Future<void> notice(Installment installment, {Rect? origin}) {
    final number = installment.notice?.number ?? 'avis';
    return _run(
      'notice',
      () => _service.noticePdf(installment.id),
      'Avis-$number.pdf',
      origin,
    );
  }

  Future<void> receipt(DocumentRef receipt, {Rect? origin}) {
    final id = receipt.id;
    if (id == null) {
      _error = 'Cette quittance ne peut pas encore être téléchargée.';
      notifyListeners();
      return Future.value();
    }
    return _run(
      'receipt',
      () => _service.receiptPdf(id),
      'Quittance-${receipt.number}.pdf',
      origin,
    );
  }

  Future<void> _run(
    String key,
    Future<Uint8List> Function() load,
    String fileName,
    Rect? origin,
  ) async {
    if (_busy != null) return;
    _busy = key;
    _error = null;
    _notify();
    try {
      final bytes = await load();
      await _sharer.share(
        bytes,
        fileName: fileName,
        mimeType: 'application/pdf',
        origin: origin,
      );
    } on FileRejectedException catch (failure) {
      _error = failure.message;
    } on ApiException catch (failure) {
      _error = ApiErrorText.of(failure);
    } on Exception catch (failure, stack) {
      logger.error(
        'Téléchargement du PDF impossible',
        error: failure,
        stack: stack,
      );
      _error = AsyncViewModel.genericFailure;
    } finally {
      _busy = null;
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
