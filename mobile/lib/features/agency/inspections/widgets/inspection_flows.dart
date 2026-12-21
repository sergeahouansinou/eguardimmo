import 'package:flutter/material.dart';

import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../models/inspection.dart';
import '../models/inspection_commands.dart';
import '../models/inspection_remark.dart';
import '../viewmodels/inspection_detail_viewmodel.dart';
import 'inspection_edit_sheet.dart';
import 'remark_answer_sheet.dart';

typedef ReportWrite = Future<bool> Function(
  Future<WriteResult> Function() action,
  String success,
);

/// Chaque écriture suit le même parcours : saisie éventuelle, confirmation
/// qui résume ce qui sera fait, puis envoi. Annuler n'envoie aucune requête.
class const InspectionFlows(
  final InspectionDetailViewModel viewModel,
  final ReportWrite report,
) {
  Future<void> edit(BuildContext context, Inspection inspection) async {
    final meta = await showAppSheet<InspectionMeta>(
      context,
      builder: (_) => InspectionEditSheet(inspection: inspection),
    );
    if (meta == null || !context.mounted) return;
    await report(() => viewModel.update(meta), 'Brouillon modifié.');
  }

  Future<void> publish(BuildContext context, Inspection inspection) async {
    final confirmed = await confirmAction(
      context,
      title: 'Publier cet état des lieux ?',
      message:
          'Les locataires du bail pourront le lire, le télécharger et faire des remarques. Une fois publié, il ne se modifie plus.'
          '${inspection.kind == InspectionKind.exit ? ' Conformité à l’entrée : ${switch (inspection.exitMatchesEntry) {
                  true => 'conforme',
                  false => 'dégradations constatées',
                  null => 'non renseignée',
                }}.' : ''}'
          ' Réalisé le ${Formatters.dateLong(inspection.performedOn)}.',
      confirmLabel: 'Publier au locataire',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (confirmed) {
      await report(viewModel.publish, 'État des lieux publié.');
    }
  }

  Future<void> answer(BuildContext context, InspectionRemark remark) async {
    final command = await showAppSheet<RemarkAnswerCommand>(
      context,
      builder: (_) => RemarkAnswerSheet(remark: remark),
    );
    if (command == null || !context.mounted) return;
    final confirmed = await confirmAction(
      context,
      title: 'Envoyer cette réponse ?',
      message:
          '${command.answer.label} : « ${command.body} » Le locataire sera prévenu et la remarque ne pourra plus recevoir d’autre réponse.',
      confirmLabel: 'Envoyer la réponse',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (confirmed) {
      await report(
        () => viewModel.answer(remark.id, command),
        'Réponse envoyée.',
      );
    }
  }
}
