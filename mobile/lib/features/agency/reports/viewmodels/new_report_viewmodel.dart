import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/report_commands.dart';
import '../models/report_enums.dart';
import '../models/report_periods.dart';
import '../models/reports_board.dart';
import '../services/reports_service.dart';

/// Formulaire de création : la période choisie détermine les mandants
/// proposés (ceux que le serveur couvre sur cette période et qui n'ont pas
/// encore de compte rendu).
class NewReportViewModel(
  final ReportsService _service,
  final String organization,
  ReportPeriod initialPeriod,
  final DateTime Function() _now, {
  final String? preselectedMandantId,
  super.logger,
}) extends AsyncViewModel<ReportsBoard> with IdempotentWrites<ReportsBoard> {
  static const _generic = 'Une erreur est survenue';

  this : _period = initialPeriod;

  ReportPeriod _period;
  final Set<String> _selected = {};
  Set<ReportSection> _sections = {...ReportSection.values};
  ReportOptions _options = const ReportOptions();
  CreationMode _mode = CreationMode.generate;
  bool _notify = true;
  bool _selectAllOnLoad = true;
  List<OutcomeOfCreation> _outcomes = const [];

  ReportPeriod get period => _period;
  Set<String> get selected => {..._selected};
  Set<ReportSection> get sections => {..._sections};
  ReportOptions get options => _options;
  CreationMode get mode => _mode;
  bool get notify => _notify;
  List<OutcomeOfCreation> get outcomes => _outcomes;
  DateTime get today => _now();
  String? get periodError => ReportPeriods.validate(_period, _now());

  @override
  Future<ReportsBoard> fetch() async {
    final board = await _service.board(
      organization,
      _period.start,
      _period.end,
    );
    final candidates = {for (final row in board.toProduce) row.mandantId};
    _selected.retainWhere(candidates.contains);
    if (_selectAllOnLoad) {
      if (preselectedMandantId case final id? when candidates.contains(id)) {
        _selected.add(id);
      } else {
        _selected.addAll(candidates);
      }
    }
    _selectAllOnLoad = false;
    return board;
  }

  Future<void> selectPeriod(ReportPeriod period) {
    _period = period;
    _selected.clear();
    _selectAllOnLoad = true;
    _outcomes = const [];
    return load(keepPrevious: false);
  }

  void toggleMandant(String id) {
    if (!_selected.remove(id)) _selected.add(id);
    notifySafely();
  }

  void toggleSection(ReportSection section) {
    final next = {..._sections};
    if (!next.remove(section)) next.add(section);
    if (next.isEmpty) return;
    _sections = next;
    notifySafely();
  }

  void setOptions(ReportOptions options) {
    _options = options;
    notifySafely();
  }

  void setMode(CreationMode mode) {
    _mode = mode;
    notifySafely();
  }

  void setNotify(bool value) {
    _notify = value;
    notifySafely();
  }

  bool get canSubmit =>
      state.dataOrNull != null &&
      _selected.isNotEmpty &&
      periodError == null &&
      !busy;

  NewReportCommand get command => NewReportCommand(
    periodKind: _period.kind,
    periodStart: _period.start,
    periodEnd: _period.end,
    mandantIds: _selected.toList()..sort(),
    sections: [
      for (final section in ReportSection.values)
        if (_sections.contains(section)) section,
    ],
    options: _options,
    mode: _mode,
    notify: _notify,
  );

  Future<WriteResult> submit() async {
    if (!canSubmit) return const WriteIgnored();
    final request = command;
    final result = await write(
      request.fingerprint,
      (key) async => _outcomes = await _service.create(
        organization,
        request,
        idempotencyKey: key,
      ),
    );
    if (result is WriteDone) await load();
    return result is WriteRefused ? _explain(result) : result;
  }

  WriteResult _explain(WriteRefused refused) {
    final generic = refused.message.startsWith(_generic);
    return switch (refused.status) {
      409 when generic => const WriteRefused(
        'Un compte rendu couvre déjà tout ou partie de cette période pour un des mandants choisis.',
        status: 409,
      ),
      422 when generic && refused.fieldErrors.isEmpty => const WriteRefused(
        'Période refusée : elle doit être terminée, couvrir un mandat et ne pas dépasser 12 mois.',
        status: 422,
      ),
      _ => refused,
    };
  }
}
