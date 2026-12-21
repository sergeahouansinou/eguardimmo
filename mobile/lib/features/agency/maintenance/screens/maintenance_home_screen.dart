import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/nav_tile.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/stat_tile.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../models/intervention_list.dart';
import '../viewmodels/interventions_list_viewmodel.dart';

class const MaintenanceHomeScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final model = context.watch<AgencyInterventionsViewModel>();
    void open(String route) => Navigator.pushNamed<Object?>(context, route);
    return SubPageScaffold(
      title: 'Maintenance',
      fallbackRoute: RouteName.agencyHome,
      body: RefreshIndicator(
        onRefresh: model.load,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenGutter),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            _Kpis(model: model),
            const SizedBox(height: AppSpacing.lg),
            const SectionLabel(title: 'Interventions'),
            RuledGroup(
              children: [
                NavTile(
                  icon: Icons.build_outlined,
                  title: 'Toutes les interventions',
                  subtitle: 'Ouvertes, terminées, archivées',
                  onTap: () => open(RouteName.agencyInterventions),
                ),
                NavTile(
                  icon: Icons.inbox_outlined,
                  title: 'Demandes des locataires',
                  subtitle: 'À qualifier ou refuser',
                  onTap: () => open(RouteName.agencyTenantRequests),
                ),
                NavTile(
                  icon: Icons.add_circle_outline,
                  title: 'Nouvelle intervention',
                  subtitle: 'Signaler un travail à faire',
                  onTap: () => open(RouteName.agencyInterventionNew),
                ),
                NavTile(
                  icon: Icons.bolt_outlined,
                  title: 'Engager une urgence',
                  subtitle: 'Travaux sans attendre le propriétaire',
                  onTap: () => open(RouteName.agencyEmergency),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            const SectionLabel(title: 'Prestataires et devis'),
            RuledGroup(
              children: [
                NavTile(
                  icon: Icons.request_quote_outlined,
                  title: 'Devis',
                  subtitle: 'À soumettre, acceptés, refusés',
                  onTap: () => open(RouteName.agencyQuotes),
                ),
                NavTile(
                  icon: Icons.engineering_outlined,
                  title: 'Prestataires',
                  subtitle: 'Annuaire, documents, factures',
                  onTap: () => open(RouteName.agencySuppliers),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            const SectionLabel(title: 'Planning'),
            RuledGroup(
              children: [
                NavTile(
                  icon: Icons.calendar_month_outlined,
                  title: 'Agenda',
                  subtitle: 'Visites, rendez-vous, créneaux',
                  onTap: () => open(RouteName.agencyPlanningHome),
                ),
                NavTile(
                  icon: Icons.checklist_outlined,
                  title: 'Tâches',
                  subtitle: 'À faire, en retard, terminées',
                  onTap: () => open(RouteName.agencyTasks),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class const _Kpis({required final AgencyInterventionsViewModel model})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AsyncBody<InterventionsPage>(
    state: model.state,
    onRetry: model.load,
    builder: (context, page) {
      final kpis = page.kpis;
      final pending = kpis.firstQuoteToSubmit;
      return RuledGroup(
        children: [
          StatTilePair(
            left: StatTile(
              label: 'Interventions ouvertes',
              value: '${kpis.open}',
              detail: kpis.urgent == 0 ? null : '${kpis.urgent} urgente(s)',
              detailTone: PillTone.danger,
            ),
            right: StatTile(
              label: 'Devis à soumettre',
              value: '${kpis.quotesToSubmit}',
              detail: pending?.title,
              detailTone: PillTone.warning,
            ),
          ),
          StatTile(
            label: 'Terminées le mois dernier',
            value: '${kpis.completedLastMonth}',
            detail: kpis.averageDays == null
                ? null
                : 'En moyenne ${kpis.averageDays} jours',
          ),
        ],
      );
    },
  );
}
