import 'dart:async';

import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../models/supplier_party.dart';
import '../services/supplier_parties_service.dart';

class const PartyResults({
  required final List<PartyHit> hits,
  required final String? nextCursor,
}) {
  bool get hasMore => nextCursor != null;
}

/// Contacts de l'annuaire : la première page s'affiche d'emblée, la saisie
/// (deux caractères au moins, après une courte pause) filtre côté serveur,
/// « Afficher plus » suit le curseur.
class PartySearchViewModel(
  final SupplierPartiesService _service,
  final String organization, {
  final Duration pause = const Duration(milliseconds: 350),
  super.logger,
}) extends AsyncViewModel<PartyResults> {
  String _query = '';
  bool _loadingMore = false;
  String? _moreError;
  Timer? _timer;

  String get query => _query;

  bool get loadingMore => _loadingMore;

  String? get moreError => _moreError;

  String get _effectiveQuery =>
      _query.trim().length >= SupplierPartiesService.minQueryLength
      ? _query
      : '';

  void search(String query) {
    _query = query;
    _moreError = null;
    _timer?.cancel();
    notifySafely();
    _timer = Timer(pause, () => load(keepPrevious: false));
  }

  @override
  Future<PartyResults> fetch() async {
    final page = await _service.search(organization, _effectiveQuery);
    return PartyResults(hits: _usable(page.items), nextCursor: page.nextCursor);
  }

  Future<void> showMore() async {
    final current = state.dataOrNull;
    final cursor = current?.nextCursor;
    if (current == null || cursor == null || _loadingMore) return;
    _loadingMore = true;
    _moreError = null;
    notifySafely();
    try {
      final page = await _service.search(
        organization,
        _effectiveQuery,
        cursor: cursor,
      );
      replaceData(
        PartyResults(
          hits: [...current.hits, ..._usable(page.items)],
          nextCursor: page.nextCursor,
        ),
      );
    } on ApiException catch (error) {
      _moreError = error.message;
    } on Exception catch (error, stack) {
      logger.error('Résultats suivants illisibles', error: error, stack: stack);
      _moreError = AsyncViewModel.genericFailure;
    } finally {
      _loadingMore = false;
      notifySafely();
    }
  }

  List<PartyHit> _usable(List<PartyHit> hits) => [
    for (final hit in hits)
      if (!hit.anonymized) hit,
  ];

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
