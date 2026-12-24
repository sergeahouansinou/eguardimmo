import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../../../core/services/api_client.dart';
import '../../../core/services/api_exception.dart';
import '../../../core/services/app_logger.dart';
import '../../../core/services/file_rejected_exception.dart';
import '../../../core/services/file_sharer.dart';
import '../../../core/state/async_view_model.dart';
import '../../../core/utils/api_error_text.dart';
import '../models/document_entry.dart';
import '../models/installment.dart';
import '../models/lease_document.dart';
import '../services/tenant_leases_service.dart';
import '../services/tenant_rent_service.dart';

/// Téléchargement des fichiers du locataire (avis, quittances, pièces du
/// bail) : un seul à la fois, l'échec reste affiché jusqu'à la tentative
/// suivante.
class TenantDownloadsViewModel(
  final TenantRentService _rent,
  final TenantLeasesService _leases,
  final FileSharer _sharer, {
  final AppLogger logger = const AppLogger(),
}) extends ChangeNotifier {
  static const _pdf = 'application/pdf';

  String? _busy;
  String? _error;
  bool _disposed = false;

  String? get error => _error;
  bool get working => _busy != null;
  bool isBusy(String key) => _busy == key;

  static String noticeKey(String installmentId) => 'notice:$installmentId';
  static String receiptKey(String receiptId) => 'receipt:$receiptId';
  static String leaseDocumentKey(String documentId) => 'lease:$documentId';

  Future<void> notice(Installment installment, {Rect? origin}) => _run(
    noticeKey(installment.id),
    () => _rent.noticePdf(installment.id),
    'Avis-${installment.notice?.number ?? 'echeance'}.pdf',
    _pdf,
    origin,
  );

  Future<void> receipt(String id, String number, {Rect? origin}) => _run(
    receiptKey(id),
    () => _rent.receiptPdf(id),
    'Quittance-$number.pdf',
    _pdf,
    origin,
  );

  Future<void> entry(DocumentEntry e, {Rect? origin}) {
    if (e.leaseDocument case final d? when e.leaseId != null) {
      return leaseDocument(e.leaseId!, d, origin: origin);
    }
    if (e.receipt case final r?) return receipt(r.id, r.number, origin: origin);
    if (e.inspection case final i?) {
      return _runFile(
        e.key,
        () => _leases.inspectionFile(i.id),
        'Etat-des-lieux-${i.kind}',
        origin,
      );
    }
    if (e.insurance case final s?) {
      return _runFile(
        e.key,
        () => _leases.insuranceFile(s.id),
        'Attestation-assurance',
        origin,
      );
    }
    return Future.value();
  }

  static const _extensions = {
    'application/pdf': 'pdf',
    'image/jpeg': 'jpg',
    'image/png': 'png',
    'image/webp': 'webp',
  };

  Future<void> _runFile(
    String key,
    Future<DownloadedFile> Function() load,
    String baseName,
    Rect? origin,
  ) => _guard(key, () async {
    final file = await load();
    final extension = _extensions[file.contentType] ?? 'pdf';
    await _sharer.share(
      file.bytes,
      fileName: '$baseName.$extension',
      mimeType: file.contentType,
      origin: origin,
    );
  });

  Future<void> leaseDocument(
    String leaseId,
    LeaseDocument document, {
    Rect? origin,
  }) {
    final type = document.mimeType;
    final name = document.shareName;
    if (!document.openable || type == null || name == null) {
      _error = 'Ce document ne peut pas être ouvert dans l’application.';
      _notify();
      return Future.value();
    }
    return _run(
      leaseDocumentKey(document.id),
      () => _leases.documentFile(leaseId, document.id, type),
      name,
      type,
      origin,
    );
  }

  Future<void> _run(
    String key,
    Future<Uint8List> Function() load,
    String fileName,
    String mimeType,
    Rect? origin,
  ) => _guard(key, () async {
    final bytes = await load();
    await _sharer.share(
      bytes,
      fileName: fileName,
      mimeType: mimeType,
      origin: origin,
    );
  });

  Future<void> _guard(String key, Future<void> Function() action) async {
    if (_busy != null) return;
    _busy = key;
    _error = null;
    _notify();
    try {
      await action();
    } on FileRejectedException catch (failure) {
      _error = failure.message;
    } on ApiException catch (failure) {
      _error = ApiErrorText.of(failure);
    } on Exception catch (failure, stack) {
      logger.error(
        'Téléchargement du document impossible',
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
