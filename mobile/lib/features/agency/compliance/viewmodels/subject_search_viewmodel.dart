import '../../../../core/state/async_view_model.dart';
import '../models/certificate_subject.dart';
import '../services/subject_lookup_service.dart';

/// Recherche d'objets (lots, baux, mandats, tiers) pour la feuille de choix.
class SubjectSearchViewModel(
  final SubjectLookupService _service,
  final String organization,
  final SubjectKind kind, {
  super.logger,
}) extends AsyncViewModel<SubjectSearch> {
  String _query = '';

  String get query => _query;

  @override
  Future<SubjectSearch> fetch() => _service.search(organization, kind, _query);

  Future<void> search(String query) {
    _query = query;
    return load(keepPrevious: false);
  }
}
