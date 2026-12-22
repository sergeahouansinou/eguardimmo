import '../../../../core/state/async_view_model.dart';
import '../models/case_filter.dart';
import '../models/case_phase.dart';
import '../models/case_summary.dart';
import '../models/recovery_case.dart';
import '../services/recovery_service.dart';

/// Liste des dossiers : la phase et le nombre d'actions viennent des
/// diligences de chaque dossier, lues par petits groupes.
class CasesViewModel(
  final RecoveryService _service,
  final String organization,
  final DateTime Function() _clock, {
  super.logger,
}) extends AsyncViewModel<List<CaseSummary>> {
  static const _batch = 6;

  String _query = '';
  CaseFilter _filter = const CaseFilter();

  String get query => _query;

  CaseFilter get filter => _filter;

  List<CaseSummary> get visible => [
    for (final item in state.dataOrNull ?? const <CaseSummary>[])
      if (_filter.matches(item, _query)) item,
  ];

  CaseOverview? get overview {
    final data = state.dataOrNull;
    return data == null ? null : CaseOverview.of(data, _clock());
  }

  void search(String text) {
    _query = text;
    notifySafely();
  }

  void filterBy(CaseFilter next) {
    _filter = next;
    notifySafely();
  }

  void resetFilter() => filterBy(const CaseFilter());

  @override
  Future<List<CaseSummary>> fetch() async {
    final cases = await _service.cases(organization);
    final summaries = <CaseSummary>[];
    for (var start = 0; start < cases.length; start += _batch) {
      final group = cases.skip(start).take(_batch).toList();
      summaries.addAll(await Future.wait([for (final c in group) _summary(c)]));
    }
    return summaries;
  }

  Future<CaseSummary> _summary(RecoveryCase item) async {
    final acts = await _service.acts(organization, item.id);
    return CaseSummary(
      recoveryCase: item,
      phase: CasePhase.of([for (final act in acts) act.type]),
      actsCount: acts.length,
    );
  }
}
