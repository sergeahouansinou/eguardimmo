import 'package:flutter/foundation.dart';

import '../../../../core/services/api_exception.dart';
import '../../../../core/services/app_logger.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/api_error_text.dart';
import '../models/library_document.dart';
import '../services/agency_documents_service.dart';

/// Fiche d'un document. La fiche vient de la liste : archivage et
/// restauration renvoient l'état du serveur, seul affiché ensuite.
class DocumentViewModel(
  final AgencyDocumentsService _service,
  final String organization,
  final LibraryDocument initial, {
  final AppLogger _logger = const AppLogger(),
}) extends ChangeNotifier {
  late LibraryDocument _document = initial;
  bool _busy = false;
  bool _changed = false;
  bool _disposed = false;

  LibraryDocument get document => _document;
  bool get busy => _busy;
  bool get changed => _changed;

  Future<WriteResult> archive() =>
      _write(() => _service.archive(organization, _document.id));

  Future<WriteResult> restore() =>
      _write(() => _service.restore(organization, _document.id));

  Future<WriteResult> _write(Future<LibraryDocument> Function() send) async {
    if (_busy) return const WriteIgnored();
    _busy = true;
    _notify();
    try {
      _document = await send();
      _changed = true;
      return const WriteDone();
    } on ApiException catch (error) {
      return WriteRefused(
        ApiErrorText.of(error),
        status: error.statusCode,
        fieldErrors: error.fieldErrors,
      );
    } on Exception catch (error, stack) {
      _logger.error('Archivage impossible', error: error, stack: stack);
      return const WriteRefused(AsyncViewModel.genericFailure);
    } finally {
      _busy = false;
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
