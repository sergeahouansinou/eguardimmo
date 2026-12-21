import 'dart:async';

import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/api_error_text.dart';
import '../models/document_kinds.dart';
import '../models/subject_option.dart';
import '../services/subject_search_service.dart';

/// Recherche d'un rattachement : un type à la fois, saisie temporisée pour ne
/// pas interroger le serveur à chaque touche.
class SubjectSearchViewModel(
  final SubjectSearchService _service,
  final String organization,
  final SubjectType initialType, {
  final Duration debounce = const Duration(milliseconds: 300),
  super.logger,
}) extends AsyncViewModel<SubjectResults> {
  late SubjectType _type = initialType;
  String _query = '';
  Timer? _timer;

  SubjectType get type => _type;
  String get query => _query;

  @override
  String messageFor(ApiException error) => ApiErrorText.of(error);

  @override
  Future<SubjectResults> fetch() =>
      _service.search(organization, _type, _query);

  Future<void> setType(SubjectType type) async {
    if (type == _type) return;
    _timer?.cancel();
    _type = type;
    await load(keepPrevious: false);
  }

  void setQuery(String query) {
    if (query == _query) return;
    _query = query;
    _timer?.cancel();
    _timer = Timer(debounce, () => unawaited(load(keepPrevious: false)));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
