import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/state/load_state.dart';
import '../../../../core/widgets/app_icon_button.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/refresh_failure_banner.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/underline_tabs.dart';
import '../../models/agency_access.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../listings/viewmodels/leads_viewmodel.dart';
import '../listings/widgets/leads_tab.dart';
import '../models/visit_access.dart';
import '../models/visit_form_args.dart';
import '../viewmodels/visit_agendas.dart';
import '../widgets/visit_agenda_tab.dart';

class const VisitsHomeScreen({super.key}) extends StatefulWidget {
  @override
  State<VisitsHomeScreen> createState() => _VisitsHomeScreenState();
}

class _VisitsHomeScreenState() extends State<VisitsHomeScreen> {
  int _tab = 0;

  Future<void> _plan(VisitAgendas agendas) async {
    final created = await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyVisitForm,
      arguments: const VisitFormArgs(),
    );
    if (created == true && mounted) await agendas.load();
  }

  @override
  Widget build(BuildContext context) {
    final agendas = context.read<VisitAgendas>();
    final access = context.watch<AgencyAccessViewModel>();
    final rights = access.state.dataOrNull;
    final canWrite = VisitAccess.canWrite(rights);
    final labels = ['À venir', 'Passées', if (canWrite) 'Demandes'];
    final tab = _tab < labels.length ? _tab : 0;
    return SubPageScaffold(
      title: 'Visites',
      fallbackRoute: RouteName.agencyHome,
      action: canWrite
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIconButton(
                  icon: Icons.add_rounded,
                  tooltip: 'Planifier une visite',
                  onPressed: () => unawaited(_plan(agendas)),
                ),
                AppIconButton(
                  icon: Icons.campaign_outlined,
                  tooltip: 'Annonces',
                  onPressed: () => unawaited(
                    Navigator.pushNamed<Object?>(
                      context,
                      RouteName.agencyListingsHome,
                    ),
                  ),
                ),
              ],
            )
          : null,
      bottom: UnderlineTabs(
        labels: labels,
        selectedIndex: tab,
        onChanged: (index) => setState(() => _tab = index),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _AccessNotice(access: access),
          Expanded(
            child: switch (tab) {
              0 => VisitAgendaTab(
                key: const ValueKey('avenir'),
                viewModel: agendas.upcoming,
              ),
              1 => VisitAgendaTab(
                key: const ValueKey('passees'),
                viewModel: agendas.past,
              ),
              _ => LeadsTab(
                key: const ValueKey('demandes'),
                viewModel: context.read<LeadsViewModel>(),
                now: context.read<AppClock>().now,
                onVisitCreated: () => unawaited(agendas.load()),
              ),
            },
          ),
        ],
      ),
    );
  }
}

class const _AccessNotice({required final AgencyAccessViewModel access})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = access.state;
    final AgencyAccess? data = state.dataOrNull;
    if (VisitAccess.isReadOnly(data)) {
      return const Padding(
        padding: EdgeInsets.all(10),
        child: InlineMessage(
          message: 'Lecture seule : votre rôle ne permet pas de planifier ni de modifier les visites.',
          tone: PillTone.info,
        ),
      );
    }
    if (data == null && state is Failed<AgencyAccess>) {
      return RefreshFailureBanner(
        message: 'Droits indisponibles : ${state.message}',
        onRetry: access.load,
        padding: const EdgeInsets.all(10),
      );
    }
    return const SizedBox.shrink();
  }
}
