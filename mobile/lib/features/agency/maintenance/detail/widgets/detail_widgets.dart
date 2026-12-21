import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/state_message.dart';

/// Groupe titré d'un onglet : titre discret, lignes en registre, ou message
/// simple quand il n'y a rien.
class const DetailSection({
  super.key,
  required final String title,
  required final List<Widget> rows,
  final Widget? trailing,
  final String? emptyMessage,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(title: title, trailing: trailing),
        if (rows.isEmpty && emptyMessage != null)
          SizedBox(height: 140, child: StateMessage(message: emptyMessage!))
        else
          RuledGroup(children: rows),
        const SizedBox(height: AppSpacing.section),
      ],
    );
  }
}

/// Ligne de registre à contenu libre.
class const DetailRow({
  super.key,
  required final Widget child,
  final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => InfoCard(onTap: onTap, child: child);
}

/// Boutons d'une ligne : passent à la ligne plutôt que de déborder.
class const RowActions({super.key, required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xs),
    child: Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xxs,
      children: children,
    ),
  );
}

class const MutedText(final String text, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: context.palette.textMuted),
  );
}

/// Titre et montant sur une ligne, sans jamais déborder.
class const TitleAmount({
  super.key,
  required final String title,
  final String? amount,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelLarge;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      children: [
        Text(title, style: style),
        if (amount != null) Text(amount!, style: style),
      ],
    );
  }
}
