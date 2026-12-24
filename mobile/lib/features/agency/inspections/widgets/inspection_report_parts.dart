import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/documents/pdf_preview.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/initials.dart';
import '../../shared/planche/planche.dart';
import '../models/inspection.dart';
import '../models/inspection_detail.dart';
import '../models/inspection_remark.dart';
import '../services/agency_inspections_service.dart';
import 'inspection_badges.dart';
import 'inspection_photo_thumb.dart';

/// Carte d'en-tête du rapport : sens, statut de publication, lot et date.
class const ReportSummaryCard(final InspectionReport report, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final inspection = report.inspection;
    final published = inspection.publishedAt;
    return PlancheCard(
      boxed: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          PlancheBadgeRow(
            badges: [
              PlancheBadge(label: inspection.kind.label),
              PlancheBadge(
                label: published == null
                    ? inspection.status.label
                    : 'Publié le ${Formatters.dateLong(published)}',
                tone: inspection.status.tone,
              ),
            ],
          ),
          Row(
            spacing: 10,
            children: [
              const PlancheThumb(),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PlancheText.t1,
                    ),
                    Text(
                      [
                        ?report.context?.tenantNames.firstOrNull,
                        Formatters.dateLong(inspection.performedOn),
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PlancheText.t2,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Cadre du PDF : pastille PDF, nom et métadonnées, puis l'aperçu des pages.
class const ReportPdfFrame(final InspectionReport report, {super.key})
    extends StatelessWidget {
  static const height = 500.0;

  String get _meta {
    final inspection = report.inspection;
    final pages = report.pageCount;
    final generated = inspection.closedAt ?? inspection.createdAt;
    return [
      if (pages != null) '$pages page${pages > 1 ? 's' : ''}',
      Formatters.fileSize(report.pdf.length),
      report.preview
          ? 'aperçu avant signature'
          : 'généré le ${Formatters.dateTime(generated.toLocal())}',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: 'Aperçu PDF de ${report.fileName}',
    child: Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: PlancheColors.surface,
        borderRadius: BorderRadius.circular(PlancheLayout.radius),
        border: Border.all(color: PlancheColors.border),
      ),
      child: Column(
        children: [
          Container(
            color: PlancheColors.white,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              spacing: 10,
              children: [
                Container(
                  width: 30,
                  height: 36,
                  alignment: Alignment.bottomCenter,
                  padding: const EdgeInsets.only(bottom: 4),
                  decoration: const BoxDecoration(
                    border: Border.fromBorderSide(
                      BorderSide(color: PlancheColors.accent, width: 1.5),
                    ),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(3),
                      topRight: Radius.circular(9),
                      bottomLeft: Radius.circular(3),
                      bottomRight: Radius.circular(3),
                    ),
                  ),
                  child: const Text(
                    'PDF',
                    style: TextStyle(
                      fontSize: 9,
                      height: 10 / 9,
                      fontWeight: FontWeight.w700,
                      color: PlancheColors.accent,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        report.fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PlancheText.t1.copyWith(fontSize: 13),
                      ),
                      Text(
                        _meta,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: PlancheText.t3,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: PlancheColors.border),
          SizedBox(
            height: height,
            child: PdfPreview(bytes: report.pdf),
          ),
        ],
      ),
    ),
  );
}

/// Signataires déclarés à la clôture : un par ligne, avec la date ou le refus.
class const ReportSignatories(final List<Signatory> signatories, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (signatories.isEmpty) return const SizedBox.shrink();
    return PlancheCard(
      boxed: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Signataires déclarés', style: PlancheText.t3),
          for (var i = 0; i < signatories.length; i++)
            PlancheKvr(
              label: '${signatories[i].name} · ${signatories[i].capacity}',
              value: signatories[i].refused
                  ? 'A refusé de signer'
                  : Formatters.dateLong(signatories[i].date),
              valueColor: signatories[i].refused ? PlancheColors.error : null,
              divider: i < signatories.length - 1,
            ),
        ],
      ),
    );
  }
}

PlancheTone _remarkKindTone(RemarkKind kind) => switch (kind) {
  RemarkKind.complement => PlancheTone.info,
  RemarkKind.heating => PlancheTone.warning,
  RemarkKind.comment => PlancheTone.neutral,
};

/// Remarque du locataire : sens, statut et date, texte, photos, réponse de
/// l'équipe ou bouton « Répondre ».
class const ReportRemarkRow({
  super.key,
  required final InspectionRemark remark,
  required final String organization,
  final VoidCallback? onReply,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final answer = remark.answer;
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          PlancheBadgeRow(
            badges: [
              PlancheBadge(
                label: remark.kind.label,
                tone: _remarkKindTone(remark.kind),
              ),
              PlancheBadge(
                label: remark.isOpen ? 'Ouverte' : 'Répondue',
                tone: remark.isOpen ? PlancheTone.warning : PlancheTone.ok,
              ),
            ],
            trailing: Text(
              Formatters.dateLong(remark.createdAt.toLocal()),
              textAlign: TextAlign.end,
              style: PlancheText.t3,
            ),
          ),
          Text(
            remark.body,
            style: const TextStyle(
              fontSize: 13,
              height: 18 / 13,
              color: PlancheColors.text,
            ),
          ),
          if (remark.photos.isNotEmpty)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final photo in remark.photos)
                  InspectionPhotoThumb(
                    size: 48,
                    label: 'Photo de la remarque',
                    load: () => context
                        .read<AgencyInspectionsService>()
                        .remarkPhoto(organization, photo.id),
                  ),
              ],
            ),
          if (answer != null)
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: PlancheColors.surface,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: answer.label,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: switch (answer) {
                          RemarkAnswer.accepted => PlancheColors.okDark,
                          RemarkAnswer.refused => PlancheColors.error,
                          RemarkAnswer.noted => PlancheColors.muted,
                        },
                      ),
                    ),
                    TextSpan(text: ' · ${remark.answerBody ?? ''}'),
                  ],
                ),
                style: const TextStyle(
                  fontSize: 12,
                  height: 16 / 12,
                  color: PlancheColors.muted,
                ),
              ),
            ),
          if (remark.isOpen && onReply != null)
            Align(
              alignment: Alignment.centerLeft,
              child: PlancheTextButton(
                label: 'Répondre',
                icon: PlancheIcons.thumbsUp,
                onPressed: onReply,
              ),
            ),
        ],
      ),
    );
  }
}

String reportTenantInitials(InspectionReport report) =>
    initialsOf(report.context?.tenantNames.firstOrNull ?? '');
