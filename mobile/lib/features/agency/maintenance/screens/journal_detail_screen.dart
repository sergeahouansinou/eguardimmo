import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/route_args.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../equipment/equipment_route_names.dart';
import '../../models/agency_intervention.dart';
import '../../models/intervention_detail.dart';
import '../../planning/widgets/planning_body.dart';
import '../../planning/widgets/planning_support.dart';
import '../../shared/planche/planche.dart';
import '../models/journal_detail.dart';
import '../viewmodels/journal_detail_viewmodel.dart';
import '../widgets/journal_sections.dart';
import '../widgets/maintenance_confirm.dart';

Color _color(JournalAction action) => switch (action) {
  JournalAction.start => PlancheColors.accentDark,
  JournalAction.complete || JournalAction.close => PlancheColors.accent,
  JournalAction.reopen => PlancheColors.warnDark,
  JournalAction.cancel => PlancheColors.error,
};

String _categoryLabel(String key) => switch (key) {
  'plumbing' => 'Plomberie',
  'electrical' => 'Électricité',
  'hvac' => 'CVC',
  'elevator' => 'Ascenseur',
  'fire_safety' => 'Sécurité incendie',
  'security' => 'Sécurité',
  'appliance' => 'Électroménager',
  'structure' => 'Structure',
  _ => 'Autre',
};

/// Planche 123 : fiche d'une intervention du journal, checklist et passage
/// d'un état à l'autre.
class const JournalDetailScreen({super.key}) extends StatelessWidget {
  void _report(BuildContext context, WriteResult result) {
    switch (result) {
      case WriteDone():
        showPlancheToast(context, 'Statut mis à jour');
      case WriteRefused(:final message):
        showPlancheToast(context, message, error: true);
      case WriteIgnored():
        break;
    }
  }

  Future<void> _run(
    BuildContext context,
    JournalDetailViewModel viewModel,
    JournalAction action,
  ) async {
    final confirmed = await confirmMaintenance(
      context,
      message: action.message,
      color: _color(action),
    );
    if (!confirmed || !context.mounted) return;
    final result = await viewModel.run(action);
    if (context.mounted) _report(context, result);
  }

  Future<void> _toggle(
    BuildContext context,
    JournalDetailViewModel viewModel,
    ChecklistItem item,
  ) async {
    final result = await viewModel.setChecked(item, !item.done);
    if (!context.mounted || result is WriteDone) return;
    _report(context, result);
  }

  PlancheDockButton _text(
    BuildContext context,
    JournalDetailViewModel viewModel,
    JournalAction action,
  ) => PlancheDockButton.text(
    label: action.label,
    danger: action == JournalAction.cancel,
    onPressed: viewModel.busy
        ? null
        : () => unawaited(_run(context, viewModel, action)),
  );

  Widget? _dock(
    BuildContext context,
    JournalDetailViewModel viewModel,
    InterventionStatus status,
  ) {
    if (!canManagePlanning(context)) return null;
    final main = switch (status) {
      InterventionStatus.scheduled => JournalAction.start,
      InterventionStatus.inProgress => JournalAction.complete,
      InterventionStatus.completed => JournalAction.close,
      _ => null,
    };
    if (main == null) return null;
    final canCancel =
        status == InterventionStatus.scheduled ||
        status == InterventionStatus.inProgress;
    return PlancheDock(
      primary: PlancheDockButton.primary(
        label: main.label,
        color: _color(main),
        loading: viewModel.busy,
        onPressed: viewModel.busy
            ? null
            : () => unawaited(_run(context, viewModel, main)),
      ),
      start: [
        if (status == InterventionStatus.completed)
          _text(context, viewModel, JournalAction.reopen),
      ],
      end: [if (canCancel) _text(context, viewModel, JournalAction.cancel)],
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<JournalDetailViewModel>();
    final journal = viewModel.state.dataOrNull;
    final dock = journal == null
        ? null
        : _dock(context, viewModel, journal.detail.status);
    final editable =
        canManagePlanning(context) &&
        journal != null &&
        !const {
          InterventionStatus.declined,
          InterventionStatus.cancelled,
          InterventionStatus.closed,
        }.contains(journal.detail.status);
    return PlanchePage(
      header: const PlancheDetailHeader(title: 'Détail intervention'),
      dock: dock,
      body: PlanningBody<JournalDetail>(
        state: viewModel.state,
        onRetry: viewModel.load,
        skeleton: SkeletonKind.detail,
        builder: (context, journal) {
          final detail = journal.detail;
          final equipment = detail.equipment;
          return PlancheScroll(
            hasDock: dock != null,
            onRefresh: viewModel.load,
            children: [
              JournalSummary(journal),
              const PlancheSectionHeader(title: 'Informations'),
              JournalInfo(detail),
              if (equipment != null) ...[
                const PlancheSectionHeader(title: 'Équipement'),
                JournalEquipmentCard(
                  equipment: equipment,
                  category: _categoryLabel(equipment.category),
                  onTap: () => unawaited(
                    Navigator.pushNamed<Object?>(
                      context,
                      EquipmentRoutes.detail,
                      arguments: ResourceArgs(equipment.id),
                    ),
                  ),
                ),
              ],
              const PlancheSectionHeader(title: 'Prestataire, visite et devis'),
              JournalSupplier(detail),
              if (detail.checklist.isNotEmpty) ...[
                PlancheSectionHeader(
                  title:
                      'Checklist (${detail.checklist.where((item) => item.done).length}/${detail.checklist.length})',
                ),
                JournalChecklist(
                  items: detail.checklist,
                  onToggle: editable && !viewModel.busy
                      ? (item) => unawaited(_toggle(context, viewModel, item))
                      : null,
                ),
              ],
              if (detail.events.isNotEmpty) ...[
                const PlancheSectionHeader(title: 'Historique'),
                JournalHistory(detail.events),
              ],
              if (detail.status == InterventionStatus.closed ||
                  detail.status == InterventionStatus.cancelled)
                PlancheBanner(
                  text: detail.status == InterventionStatus.closed
                      ? 'Intervention clôturée'
                      : 'Intervention annulée',
                  icon: PlancheIcons.checkCircle,
                  tone: PlancheTone.neutral,
                ),
            ],
          );
        },
      ),
    );
  }
}
