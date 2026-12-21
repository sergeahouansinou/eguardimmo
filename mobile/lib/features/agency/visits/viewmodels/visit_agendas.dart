import 'dart:async';

import '../../../../core/services/app_clock.dart';
import '../services/visits_service.dart';
import 'visits_agenda_viewmodel.dart';

class VisitAgendas(
  final VisitsService service,
  final String organization,
  final AppClock clock,
) {
  late final VisitsAgendaViewModel upcoming = VisitsAgendaViewModel(
    service,
    organization,
    clock,
    direction: AgendaDirection.upcoming,
  );
  late final VisitsAgendaViewModel past = VisitsAgendaViewModel(
    service,
    organization,
    clock,
    direction: AgendaDirection.past,
  );

  Future<void> load() => Future.wait([upcoming.load(), past.load()]);

  void start() => unawaited(load());

  void dispose() {
    upcoming.dispose();
    past.dispose();
  }
}
