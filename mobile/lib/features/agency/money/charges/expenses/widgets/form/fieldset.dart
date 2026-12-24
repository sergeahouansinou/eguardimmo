import 'package:flutter/material.dart';

import '../../../../../../../core/theme/app_palette.dart';
import '../../../../../../../core/theme/app_spacing.dart';

abstract final class FormMetrics() {
  static const radius = 14.0;
  static const inset = 14.0;
  static const labelWidth = 122.0;
  static const rowHeight = 48.0;
  static const inputHeight = 46.0;
  static const pairHeight = 54.0;
  static const stackedLabelScale = 1.3;
  static const minRowWidth = 270.0;
}

/// Groupe de champs : un seul cadre fin, un filet entre deux rangées.
class const ExpenseFieldset({super.key, required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final rows = [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) Divider(height: 1, color: p.border),
        children[i],
      ],
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(FormMetrics.radius),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(FormMetrics.radius - 1),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rows,
        ),
      ),
    );
  }
}

class const FieldLabel({
  super.key,
  required final String text,
  final bool required = false,
  final bool small = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context).textTheme;
    final style = small
        ? theme.labelSmall?.copyWith(color: p.textSubtle)
        : theme.labelMedium?.copyWith(color: p.textMuted);
    return Text.rich(
      TextSpan(
        text: text,
        children: [
          if (required)
            TextSpan(
              text: '\u00a0*',
              style: TextStyle(color: p.danger),
            ),
        ],
      ),
      style: style,
    );
  }
}

class const FieldError(final String text, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      text,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: context.palette.onDangerSoft),
    ),
  );
}

/// Rangée « libellé à gauche, saisie à droite » ; sur un écran étroit ou un
/// texte très agrandi, le libellé passe au-dessus.
class const FieldRow({
  super.key,
  required final String label,
  required final Widget child,
  final bool required = false,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scaled =
        MediaQuery.textScalerOf(context).scale(1) >
        FormMetrics.stackedLabelScale;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: FormMetrics.inset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final stacked =
                  scaled || constraints.maxWidth < FormMetrics.minRowWidth;
              return stacked
                  ? Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FieldLabel(text: label, required: required),
                          child,
                        ],
                      ),
                    )
                  : ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: FormMetrics.rowHeight,
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: FormMetrics.labelWidth,
                            child: FieldLabel(text: label, required: required),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(child: child),
                        ],
                      ),
                    );
            },
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: FieldError(error!),
            ),
        ],
      ),
    );
  }
}

/// Rangée à libellé au-dessus : pastilles, segments, justificatif. Avec
/// [bleed], le contenu défile jusqu'aux bords du cadre.
class const FieldStack({
  super.key,
  required final String label,
  required final Widget child,
  final bool required = false,
  final String? error,
  final String? hint,
  final bool bleed = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    const inset = EdgeInsets.symmetric(horizontal: FormMetrics.inset);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md - 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs + 2,
        children: [
          Padding(
            padding: inset,
            child: FieldLabel(text: label, required: required),
          ),
          if (bleed) child else Padding(padding: inset, child: child),
          if (hint != null)
            Padding(
              padding: inset,
              child: Text(
                hint!,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: p.textSubtle),
              ),
            ),
          if (error != null) Padding(padding: inset, child: FieldError(error!)),
        ],
      ),
    );
  }
}

/// Deux champs côte à côte, libellé réduit au-dessus de chacun.
class const FieldPair({
  super.key,
  required final String leftLabel,
  required final Widget left,
  required final String rightLabel,
  required final Widget right,
  final bool leftRequired = false,
  final bool rightRequired = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    Widget cell(String label, bool required, Widget child) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FieldLabel(text: label, required: required, small: true),
          child,
        ],
      ),
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: FormMetrics.pairHeight),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(width: FormMetrics.inset),
            Expanded(child: cell(leftLabel, leftRequired, left)),
            VerticalDivider(width: 1, color: p.border),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: cell(rightLabel, rightRequired, right)),
            const SizedBox(width: FormMetrics.inset),
          ],
        ),
      ),
    );
  }
}

/// Phrase d'aide ou d'avertissement sous un groupe de champs.
class const FieldNote({
  super.key,
  required final String text,
  required final IconData icon,
  final bool warning = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = warning ? p.onWarningSoft : p.textSubtle;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: FormMetrics.inset,
        vertical: AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.sm - 2,
        children: [
          ExcludeSemantics(child: Icon(icon, size: 14, color: color)),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
