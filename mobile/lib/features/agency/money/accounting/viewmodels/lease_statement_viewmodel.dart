import '../../../../../core/services/api_exception.dart';
import '../../../../../core/state/async_view_model.dart';
import '../models/lease_movements.dart';
import '../models/line_filters.dart';
import '../services/lease_accounting_service.dart';
import 'accounting_loader.dart';

/// Situation d'un bail : synthèse du serveur et mouvements de la période,
/// pages ajoutées à la demande.
class LeaseStatementViewModel(
  final LeaseAccountingService _service,
  final String organization,
  final String lease,
  final String currency, {
  final DateTime Function() clock = DateTime.now,
  super.logger,
}) extends AccountingLoader<LeaseMovements> {
  late DateTime _from = DateTime(clock().year);
  late DateTime _to = DateTime(clock().year, clock().month, clock().day);
  SideFilter? _side;
  Lettering _lettering = Lettering.all;
  String _query = '';
  bool _loadingMore = false;
  String? _moreFailure;

  DateTime get from => _from;
  DateTime get to => _to;
  SideFilter? get side => _side;
  Lettering get lettering => _lettering;
  String get query => _query;
  bool get loadingMore => _loadingMore;
  String? get moreFailure => _moreFailure;

  bool get hasMore {
    final data = state.dataOrNull;
    return data != null && data.totals.hasMoreAfter(data.lines.length);
  }

  @override
  Future<LeaseMovements> fetch() {
    _moreFailure = null;
    return _page(1);
  }

  Future<void> loadMore() async {
    final current = state.dataOrNull;
    if (current == null || !hasMore || _loadingMore) return;
    _loadingMore = true;
    _moreFailure = null;
    notifySafely();
    try {
      final next = await _page(current.totals.page + 1);
      replaceData(current.append(next));
    } on ApiException catch (error) {
      _moreFailure = AccountingLoader.describe(error);
    } on Exception catch (error, stack) {
      logger.error('Chargement des mouvements', error: error, stack: stack);
      _moreFailure = AsyncViewModel.genericFailure;
    } finally {
      _loadingMore = false;
      notifySafely();
    }
  }

  Future<void> apply({
    required DateTime from,
    required DateTime to,
    SideFilter? side,
    Lettering lettering = Lettering.all,
    String query = '',
  }) {
    _from = from;
    _to = to;
    _side = side;
    _lettering = lettering;
    _query = query;
    return load(keepPrevious: false);
  }

  Future<LeaseMovements> _page(int page) => _service.movements(
    organization,
    lease,
    currency: currency,
    from: _from,
    to: _to,
    side: _side,
    lettering: _lettering,
    query: _query,
    page: page,
  );
}
