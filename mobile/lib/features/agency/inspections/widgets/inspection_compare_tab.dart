import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/inspection.dart';
import '../models/inspection_detail.dart';

typedef OpenInspectionDocument = void Function(Inspection inspection);

/// Comparaison entrée / sortie du bail. Le serveur ne conserve ni pièces ni
/// éléments : la comparaison porte sur ce qu'il stocke (dates, auteur,
/// signataires, conformité déclarée) et chaque PDF s'ouvre à côté.
class const InspectionCompareTab({
  super.key,
  required final InspectionDetail detail,
  required final OpenInspectionDocument onOpenDocument,
  final VoidCallback? onDeclareConformity,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: context.palette.textMuted,
    );
    final current = detail.inspection;
    final other = detail.counterpart;
    if (other == null) {
      return InfoCard(
        child: Text(
          current.kind == InspectionKind.entry
              ? 'Aucun état des lieux de sortie n’est enregistré pour ce bail.'
              : 'Aucun état des lieux d’entrée n’est enregistré pour ce bail : la comparaison est impossible.',
          style: theme.textTheme.bodyMedium,
        ),
      );
    }
    final entry = current.kind == InspectionKind.entry ? current : other;
    final exit = current.kind == InspectionKind.exit ? current : other;
    final days = exit.performedOn.difference(entry.performedOn).inDays;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Verdict(exit: exit, onDeclare: onDeclareConformity),
        const SizedBox(height: AppSpacing.md),
        InfoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _Line(
                label: '',
                entry: 'Entrée',
                exit: 'Sortie',
                head: true,
              ),
              _Line(
                label: 'Date',
                entry: Formatters.dateLong(entry.performedOn),
                exit: Formatters.dateLong(exit.performedOn),
              ),
              _Line(
                label: 'Réalisé par',
                entry: entry.performer.label,
                exit: exit.performer.label,
              ),
              _Line(
                label: 'Signatures',
                entry: _signed(entry),
                exit: _signed(exit),
              ),
              _Line(
                label: 'Publication',
                entry: entry.isPublished ? 'Publié' : 'Brouillon',
                exit: exit.isPublished ? 'Publié' : 'Brouillon',
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                days >= 0
                    ? 'Durée entre les deux états des lieux : ${_duration(days)}.'
                    : 'La sortie est antérieure à l’entrée : vérifiez les dates.',
                style: muted,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            AppButton(
              label: 'PDF d’entrée',
              style: AppButtonStyle.outline,
              onPressed: () => onOpenDocument(entry),
            ),
            AppButton(
              label: 'PDF de sortie',
              style: AppButtonStyle.outline,
              onPressed: () => onOpenDocument(exit),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Le détail pièce par pièce figure dans les deux PDF : le serveur ne conserve pas les éléments relevés.',
          style: muted,
        ),
      ],
    );
  }

  static String _signed(Inspection inspection) => inspection.signatories.isEmpty
      ? 'Non signé'
      : inspection.signatories.map((s) => s.name).join(', ');

  static String _duration(int days) {
    if (days < 31) return days <= 1 ? '$days jour' : '$days jours';
    final months = days ~/ 30;
    return months == 1 ? '1 mois' : '$months mois';
  }
}

class const _Verdict({
  required final Inspection exit,
  final VoidCallback? onDeclare,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (label, tone, text) = switch (exit.exitMatchesEntry) {
      true => (
        'Conforme à l’entrée',
        PillTone.success,
        'La sortie est déclarée conforme à l’entrée.',
      ),
      false => (
        'Dégradations constatées',
        PillTone.danger,
        'La sortie est déclarée non conforme à l’entrée : des dégradations sont constatées.',
      ),
      null => (
        'Conformité à renseigner',
        PillTone.warning,
        'La conformité de la sortie à l’entrée n’est pas encore déclarée ; elle est exigée avant la publication.',
      ),
    };
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatusPill(label: label, tone: tone),
          const SizedBox(height: AppSpacing.xs),
          Text(text, style: theme.textTheme.bodyMedium),
          if (onDeclare != null) ...[
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'Renseigner la conformité',
              style: AppButtonStyle.outline,
              onPressed: onDeclare,
            ),
          ],
        ],
      ),
    );
  }
}

class const _Line({
  required final String label,
  required final String entry,
  required final String exit,
  final bool head = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = head
        ? theme.textTheme.labelLarge
        : theme.textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: context.palette.textMuted,
              ),
            ),
          ),
          Expanded(flex: 4, child: Text(entry, style: style)),
          const SizedBox(width: AppSpacing.sm),
          Expanded(flex: 4, child: Text(exit, style: style)),
        ],
      ),
    );
  }
}
