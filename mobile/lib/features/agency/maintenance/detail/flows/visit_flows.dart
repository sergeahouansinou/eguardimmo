import 'package:flutter/material.dart';

import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../../../models/intervention_detail.dart';
import '../../../widgets/intervention_flows.dart';
import '../models/detail_commands.dart';
import '../viewmodels/intervention_work_actions.dart';
import '../widgets/visit_sheet.dart';

class const VisitFlows(
  final InterventionWorkActions work,
  final ReportWrite report,
) {
  Future<void> plan(BuildContext context, InterventionDetail detail) async {
    final command = await showAppSheet<VisitCommand>(
      context,
      builder: (_) => VisitSheet(prefilledPhone: detail.supplierContact?.phone),
    );
    if (command == null || !context.mounted) return;
    final confirmed = await _confirm(
      context,
      title: 'Planifier cette visite ?',
      message: '${_when(command)}. Le locataire est prévenu du rendez-vous.',
      label: 'Confirmer la planification',
    );
    if (confirmed) {
      await report(() => work.createVisit(command), 'Visite planifiée.');
    }
  }

  Future<void> counter(BuildContext context, InterventionVisit visit) async {
    final command = await showAppSheet<VisitCommand>(
      context,
      builder: (_) => VisitSheet(initial: visit),
    );
    if (command == null || !context.mounted) return;
    final confirmed = await _confirm(
      context,
      title: 'Contre-proposer ce créneau ?',
      message:
          '${_when(command)}. La visite repasse « Proposée » et doit être de nouveau confirmée.',
      label: 'Confirmer la contre-proposition',
    );
    if (confirmed) {
      await report(
        () => work.counterVisit(visit.id, command),
        'Contre-proposition envoyée.',
      );
    }
  }

  Future<void> confirm(BuildContext context, InterventionVisit visit) async {
    final report_ = visit.status == VisitStatus.rescheduleRequested;
    final confirmed = await _confirm(
      context,
      title: report_ ? 'Accepter le report ?' : 'Confirmer cette visite ?',
      message: report_
          ? 'La visite est déplacée au ${visit.requestedWhen}.'
          : 'La visite du ${visit.when} est confirmée.',
      label: report_ ? 'Confirmer le report' : 'Confirmer la visite',
    );
    if (confirmed) {
      await report(
        () => work.confirmVisit(visit.id),
        report_ ? 'Report accepté.' : 'Visite confirmée.',
      );
    }
  }

  Future<void> markDone(BuildContext context, InterventionVisit visit) async {
    final confirmed = await _confirm(
      context,
      title: 'Marquer la visite comme faite ?',
      message:
          'La visite du ${visit.when} a bien eu lieu : les travaux démarrent.',
      label: 'Confirmer la visite effectuée',
    );
    if (confirmed) {
      await report(() => work.completeVisit(visit.id), 'Visite effectuée.');
    }
  }

  Future<void> noShow(BuildContext context, InterventionVisit visit) async {
    final confirmed = await _confirm(
      context,
      title: 'Prestataire absent ?',
      message: 'Le prestataire ne s’est pas présenté le ${visit.when}.',
      label: 'Confirmer l’absence',
      destructive: true,
    );
    if (confirmed) {
      await report(() => work.markNoShow(visit.id), 'Absence enregistrée.');
    }
  }

  Future<void> cancel(BuildContext context, InterventionVisit visit) async {
    final confirmed = await _confirm(
      context,
      title: 'Annuler cette visite ?',
      message: 'La visite du ${visit.when} est annulée.',
      label: 'Confirmer l’annulation de la visite',
      destructive: true,
    );
    if (confirmed) {
      await report(() => work.cancelVisit(visit.id), 'Visite annulée.');
    }
  }

  static String _when(VisitCommand command) =>
      'Visite le ${Formatters.dateLong(command.scheduledOn)}, ${command.slot.label.toLowerCase()}';

  Future<bool> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String label,
    bool destructive = false,
  }) => confirmAction(
    context,
    title: title,
    message: message,
    confirmLabel: label,
    keepLabel: 'Revenir',
    destructive: destructive,
  );
}
