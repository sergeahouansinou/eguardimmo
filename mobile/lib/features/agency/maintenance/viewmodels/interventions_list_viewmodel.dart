import '../../../../core/state/async_view_model.dart';
import '../../models/agency_intervention.dart';
import '../models/intervention_list.dart';
import '../services/agency_interventions_service.dart';

class AgencyInterventionsViewModel(
  final AgencyInterventionsService _service,
  final String organization, {
  final String? origin,
  final InterventionStatus? fixedStatus,
  super.logger,
}) extends AsyncViewModel<InterventionsPage> {
  InterventionTab _tab = InterventionTab.open;
  InterventionStatus? _status;

  InterventionTab get tab => _tab;

  InterventionStatus? get status => fixedStatus ?? _status;

  static List<InterventionStatus> statusesOf(InterventionTab tab) =>
      switch (tab) {
        InterventionTab.open => const [
          InterventionStatus.reported,
          InterventionStatus.qualified,
          InterventionStatus.quoting,
          InterventionStatus.awaitingApproval,
          InterventionStatus.approved,
          InterventionStatus.scheduled,
          InterventionStatus.inProgress,
        ],
        InterventionTab.done => const [
          InterventionStatus.completed,
          InterventionStatus.invoiced,
          InterventionStatus.closed,
        ],
        InterventionTab.archived => const [
          InterventionStatus.declined,
          InterventionStatus.cancelled,
        ],
      };

  Future<void> select(InterventionTab tab) {
    if (tab == _tab) return Future.value();
    _tab = tab;
    _status = null;
    return load(keepPrevious: false);
  }

  Future<void> selectStatus(InterventionStatus? status) {
    if (status == _status) return Future.value();
    _status = status;
    return load(keepPrevious: false);
  }

  @override
  Future<InterventionsPage> fetch() => _service.list(
    organization,
    tab: _tab,
    origin: origin,
    status: status?.key,
  );
}
