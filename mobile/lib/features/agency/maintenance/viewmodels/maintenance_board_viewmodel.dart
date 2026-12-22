import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../equipment/models/equipment.dart';
import '../../equipment/services/equipment_service.dart';
import '../../maintenance_plans/models/maintenance_plan.dart';
import '../../maintenance_plans/services/maintenance_plans_service.dart';
import '../../models/agency_intervention.dart';
import '../../planning/viewmodels/parallel_reads.dart';
import '../models/maintenance_board.dart';
import '../services/maintenance_board_service.dart';
import '../services/maintenance_catalog_service.dart';

class MaintenanceBoardViewModel(
  final MaintenanceBoardService _board,
  final EquipmentService _equipment,
  final MaintenancePlansService _plans,
  final MaintenanceCatalogService _catalog,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<MaintenanceBoard>
    with IdempotentWrites<MaintenanceBoard> {
  BoardTab _tab = BoardTab.journal;
  JournalFilter _journal = JournalFilter.all;
  EquipmentFilter _equipmentFilter = EquipmentFilter.all;
  PlanFilter _planFilter = PlanFilter.all;
  int _generated = 0;

  BoardTab get tab => _tab;
  JournalFilter get journalFilter => _journal;
  EquipmentFilter get equipmentFilter => _equipmentFilter;
  PlanFilter get planFilter => _planFilter;
  int get generated => _generated;

  bool get filtered => switch (_tab) {
    BoardTab.journal => _journal != JournalFilter.all,
    BoardTab.equipment => _equipmentFilter != EquipmentFilter.all,
    BoardTab.plans => _planFilter != PlanFilter.all,
  };

  @override
  Future<MaintenanceBoard> fetch() async {
    final natures = _catalog.natures(organization)..ignore();
    final (overview, interventions, equipment, plans) = await (
      _board.overview(organization),
      _board.interventions(organization),
      _equipment.list(organization),
      _plans.list(organization),
    ).read;
    return MaintenanceBoard(
      overview: overview,
      interventions: interventions,
      equipment: equipment,
      plans: plans,
      natures: {for (final nature in await natures) nature.id: nature.label},
    );
  }

  List<AgencyIntervention> visibleJournal(
    MaintenanceBoard board,
    DateTime now,
  ) => [
    for (final intervention in board.interventions)
      if (_journal.accepts(intervention, now)) intervention,
  ];

  List<Equipment> visibleEquipment(MaintenanceBoard board) => [
    for (final equipment in board.equipment)
      if (_equipmentFilter.status == null ||
          equipment.status == _equipmentFilter.status)
        equipment,
  ];

  List<MaintenancePlan> visiblePlans(MaintenanceBoard board) => [
    for (final plan in board.plans)
      if (_planFilter.active == null || plan.isActive == _planFilter.active)
        plan,
  ];

  void selectTab(BoardTab value) {
    if (value == _tab) return;
    _tab = value;
    _journal = JournalFilter.all;
    _equipmentFilter = EquipmentFilter.all;
    _planFilter = PlanFilter.all;
    notifySafely();
  }

  void selectJournal(JournalFilter value) {
    _journal = value;
    notifySafely();
  }

  void selectEquipment(EquipmentFilter value) {
    _equipmentFilter = value;
    notifySafely();
  }

  void selectPlans(PlanFilter value) {
    _planFilter = value;
    notifySafely();
  }

  Future<WriteResult> generate() async {
    final result = await write('generate', (_) async {
      _generated = await _plans.generate(organization);
    });
    if (result is WriteDone) await load();
    return result;
  }
}
