import 'package:flutter/material.dart';

import '../../../../../core/models/money.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_radius.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../viewmodels/credit_note_detail_viewmodel.dart';
import 'invoice_sections.dart';

/// Cartouche d'un avoir : numéro, type, dates, facture d'origine (qui
/// s'ouvre), envoi et motif.
class const CreditNoteHeader({
  super.key,
  required final CreditNoteFile file,
  required final VoidCallback onOpenOrigin,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final note = file.note;
    final sent = note.sentAt;
    return PieceHeader(
      title: note.title,
      subtitle: recipientLine(file.recipient?.name, file.recipient?.isCompany),
      pills: [
        StatusPill(
          label: file.isFull ? 'Total' : 'Partiel',
          tone: file.isFull ? PillTone.neutral : PillTone.info,
        ),
        const StatusPill(label: 'Émis', tone: PillTone.success),
      ],
      rows: [
        KeyValueRow(label: 'Émis le', value: dayText(note.issuedOn)),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Facture d’origine',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w400,
                    color: p.textMuted,
                  ),
                ),
              ),
              Flexible(
                child: Semantics(
                  button: true,
                  child: InkWell(
                    onTap: onOpenOrigin,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppSpacing.control,
                      ),
                      child: Align(
                        widthFactor: 1,
                        child: Text(
                          file.origin.title,
                          textAlign: TextAlign.end,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: PillTone.success.color(p),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        KeyValueRow(
          label: 'Envoi au destinataire',
          value: sentText(sent, 'Non envoyé'),
          tone: sent == null ? PillTone.warning : PillTone.success,
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md),
          child: Text('Motif', style: theme.textTheme.labelLarge),
        ),
        Container(
          margin: const EdgeInsets.only(top: AppSpacing.xs),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: p.surfaceMuted,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Text(
            note.creditReason ?? '—',
            style: theme.textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }
}

/// Montant crédité : TVA par taux, HT, TVA et TTC lus sur l'avoir.
class const CreditNoteTotals({super.key, required final CreditNoteFile file})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final note = file.note;
    Money money(int minor) => Money(minor, note.currency);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Montant crédité'),
        InfoCard(
          child: Column(
            children: [
              for (final tax in note.taxes)
                KeyValueRow(
                  label: '${tax.label} sur ${money(tax.baseAmount).text}',
                  value: money(tax.taxAmount).text,
                ),
              const Divider(height: 1),
              KeyValueRow(label: 'Total HT', value: note.totalNet.text),
              KeyValueRow(label: 'Total TVA', value: note.totalTax.text),
              KeyValueRow(
                label: 'Total TTC',
                value: note.totalGross.text,
                emphasized: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Effet de l'avoir sur la facture d'origine : avoirs, règlements, reste dû.
class const CreditImputation({super.key, required final CreditNoteFile file})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final origin = file.origin;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Imputation'),
        InfoCard(
          child: Column(
            children: [
              KeyValueRow(
                label: 'Facture ${origin.title} · TTC',
                value: origin.totalGross.text,
              ),
              KeyValueRow(
                label: 'Avoirs émis (dont celui-ci)',
                value: '−${file.credited.text}',
              ),
              KeyValueRow(
                label: 'Règlements reçus',
                value: '−${origin.received().text}',
                tone: PillTone.success,
              ),
              KeyValueRow(
                label: 'Reste dû sur la facture',
                value: (origin.outstanding ?? Money(0, origin.currency)).text,
                tone: PillTone.danger,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
