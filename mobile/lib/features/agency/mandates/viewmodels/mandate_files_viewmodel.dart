import '../../../../core/services/api_exception.dart';
import '../../../../core/services/file_rejected_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/api_error_text.dart';
import '../models/mandate_documents.dart';
import '../models/mandate_options.dart';
import '../services/mandate_files_service.dart';
import '../services/mandate_options_service.dart';

/// Pièces déposées pour un mandat (bibliothèque) et dépôt d'une nouvelle
/// pièce : seul un fichier déposé pour ce mandat peut être signé, partagé ou
/// joint à un avenant.
class MandateFilesViewModel(
  final MandateFilesService _service,
  final MandateFilePicker _picker,
  final String organization,
  final String mandateId, {
  super.logger,
}) extends AsyncViewModel<List<LibraryFile>> {
  bool _uploading = false;
  String? _uploadError;

  bool get uploading => _uploading;
  String? get uploadError => _uploadError;

  @override
  Future<List<LibraryFile>> fetch() =>
      _service.library(organization, mandateId);

  Future<UploadedFile?> pickAndUpload() async {
    if (_uploading) return null;
    _uploading = true;
    _uploadError = null;
    notifySafely();
    try {
      final picked = await _picker.pick();
      if (picked == null) return null;
      final uploaded = await _service.upload(organization, mandateId, picked);
      await load();
      return uploaded;
    } on FileRejectedException catch (error) {
      _uploadError = error.message;
    } on ApiException catch (error) {
      _uploadError = ApiErrorText.of(error);
    } on Exception catch (error, stack) {
      logger.error('Dépôt impossible', error: error, stack: stack);
      _uploadError = AsyncViewModel.genericFailure;
    } finally {
      _uploading = false;
      notifySafely();
    }
    return null;
  }

  /// Dépose une pièce dans la bibliothèque du mandat ; renvoie son nom, ou
  /// null si rien n'a été déposé (choix annulé ou refus, `uploadError` dit
  /// pourquoi).
  Future<String?> pickAndFile() async {
    if (_uploading) return null;
    _uploading = true;
    _uploadError = null;
    notifySafely();
    try {
      final picked = await _picker.pick();
      if (picked == null) return null;
      await _service.fileToLibrary(organization, mandateId, picked);
      await load();
      return picked.name;
    } on FileRejectedException catch (error) {
      _uploadError = error.message;
    } on ApiException catch (error) {
      _uploadError = ApiErrorText.of(error);
    } on Exception catch (error, stack) {
      logger.error('Dépôt impossible', error: error, stack: stack);
      _uploadError = AsyncViewModel.genericFailure;
    } finally {
      _uploading = false;
      notifySafely();
    }
    return null;
  }
}

class SearchOptionsViewModel<T>(
  final Future<List<T>> Function(String query) _search, {
  super.logger,
}) extends AsyncViewModel<List<T>> {
  String _query = '';

  Future<void> search(String query) {
    _query = query;
    return load(keepPrevious: false);
  }

  @override
  Future<List<T>> fetch() => _search(_query);
}

SearchOptionsViewModel<PartyOption> partySearch(
  MandateOptionsService service,
  String organization,
) => SearchOptionsViewModel((query) => service.parties(organization, query));

SearchOptionsViewModel<UnitOption> unitSearch(
  MandateOptionsService service,
  String organization,
) => SearchOptionsViewModel((query) => service.units(organization, query));
