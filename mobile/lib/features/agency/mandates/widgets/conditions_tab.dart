import 'package:flutter/material.dart';

import '../../kit/kit_sections.dart';
import '../../kit/kit_style.dart';
import '../display/mandate_labels.dart';
import '../models/mandate_detail.dart';
import '../models/mandate_enums.dart';
import 'mandate_icons.dart';
import 'mandate_manage_row.dart';

/// Gestes de la fiche ; un geste nul est grisé ou absent selon le statut.
class const MandateGestures({
  final VoidCallback? amend,
  final VoidCallback? renew,
  final VoidCallback? toggleSuspend,
  final VoidCallback? end,
  final VoidCallback? activate,
  final VoidCallback? editDraft,
  final VoidCallback? archive,
  final VoidCallback? restore,
}) {}

List<Widget> conditionsChildren(
  MandateDetail detail, {
  required MandateGestures gestures,
  required bool canWrite,
}) {
  final mandate = detail.summary;
  final terms = mandate.terms;
  final closed =
      mandate.status == MandateStatus.terminated ||
      mandate.status == MandateStatus.expired;
  final suspended = mandate.status == MandateStatus.suspended;
  final rows = <Widget>[];
  if (canWrite && !mandate.isArchived) {
    if (mandate.status == MandateStatus.draft) {
      rows
        ..add(
          MandateManageRow(
            icon: KitIcons.toastCheck,
            label: 'Activer le mandat',
            onTap: gestures.activate,
          ),
        )
        ..add(
          MandateManageRow(
            icon: MandateIcons.pencil,
            label: 'Modifier le brouillon',
            onTap: gestures.editDraft,
          ),
        )
        ..add(
          MandateManageRow(
            icon: KitIcons.file,
            label: 'Archiver le brouillon',
            onTap: gestures.archive,
          ),
        );
    } else {
      final enabled = !closed;
      rows
        ..add(
          MandateManageRow(
            icon: MandateIcons.pencil,
            label: 'Modifier les conditions (avenant)',
            onTap: enabled ? gestures.amend : null,
          ),
        )
        ..add(
          MandateManageRow(
            icon: MandateIcons.renew,
            label: 'Renouveler le mandat',
            onTap: enabled ? gestures.renew : null,
          ),
        )
        ..add(
          MandateManageRow(
            icon: suspended ? MandateIcons.resume : MandateIcons.pause,
            label: suspended ? 'Reprendre le mandat' : 'Suspendre le mandat',
            onTap: enabled ? gestures.toggleSuspend : null,
          ),
        )
        ..add(
          MandateManageRow(
            icon: KitIcons.close,
            label: 'Mettre fin au mandat',
            danger: true,
            onTap: enabled ? gestures.end : null,
          ),
        );
      if (closed) {
        rows.add(
          MandateManageRow(
            icon: KitIcons.file,
            label: 'Archiver le mandat',
            onTap: gestures.archive,
          ),
        );
      }
    }
  } else if (canWrite && mandate.isArchived) {
    rows.add(
      MandateManageRow(
        icon: KitIcons.undo,
        label: 'Restaurer le mandat',
        onTap: gestures.restore,
      ),
    );
  }
  return [
    Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: KitFacts(
        rows: [
          ('Commission de gestion', MandateText.commission(terms)),
          ('Calculée sur', MandateText.feeBase(terms?.feeBase)),
          ('Minimum mensuel', terms?.feeMinimum.text ?? '—'),
          ('Taxe', terms?.taxMode.label ?? '—'),
          (
            'Mise en location',
            MandateText.optionalRate(terms?.lettingFeeBasisPoints),
          ),
          (
            'Reversement au propriétaire',
            terms == null ? '—' : 'Le ${terms.payoutDay} du mois',
          ),
          ('Travaux sans accord jusqu’à', terms?.worksLimit.text ?? '—'),
          (
            'Honoraires de travaux',
            MandateText.optionalRate(terms?.worksFeeBasisPoints),
          ),
        ],
      ),
    ),
    if (rows.isNotEmpty) ...[
      const KitSection(title: 'Gestion du mandat'),
      KitRegister(children: rows),
    ],
  ];
}
