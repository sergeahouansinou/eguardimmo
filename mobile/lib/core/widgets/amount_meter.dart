import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';

/// Jauge de règlement : part réglée et reste, avec leurs montants. À réserver
/// aux sommes dont la progression aide à décider (échéance, solde).
class const AmountMeter({
  super.key,
  required final double ratio,
  required final String doneLabel,
  required final String doneValue,
  required final String restLabel,
  required final String restValue,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final clamped = ratio.isNaN ? 0.0 : ratio.clamp(0.0, 1.0);
    final percent = (clamped * 100).round();
    final settled = clamped >= 1;
    final fill = settled ? p.onSuccessSoft : p.link;
    final muted = theme.textTheme.labelSmall?.copyWith(color: p.textMuted);
    return Semantics(
      label:
          '$doneLabel $doneValue, $restLabel $restValue, réglé à $percent pour cent',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(doneLabel, style: muted),
                      Text(doneValue, style: theme.textTheme.titleMedium),
                    ],
                  ),
                ),
                Text(
                  '$percent %',
                  style: theme.textTheme.labelLarge?.copyWith(color: fill),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(restLabel, style: muted),
                      Text(restValue, style: theme.textTheme.titleMedium),
                    ],
                  ),
                ),
              ],
            ),
            ClipRRect(
              borderRadius: const BorderRadius.all(
                Radius.circular(AppRadius.pill),
              ),
              child: SizedBox(
                height: 8,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: clamped),
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(color: p.surfaceMuted),
                      FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: value,
                        child: ColoredBox(color: fill),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
