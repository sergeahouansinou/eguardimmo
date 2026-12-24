import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_palette.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/ruled.dart';
import 'reg_style.dart';

class const RegList({super.key, required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RuledGroup(
    children: [
      for (final child in children)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: child,
        ),
    ],
  );
}

class const RegCard({
  super.key,
  required final List<Widget> children,
  final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: children,
    );
    return onTap == null ? column : InkWell(onTap: onTap, child: column);
  }
}

class const Kvr({
  super.key,
  required final String label,
  required final String value,
  final RegTone? tone,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: MergeSemantics(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          spacing: 8,
          children: [
            Flexible(
              child: Text(
                label,
                style: RegText.secondary(
                  context,
                ).copyWith(fontSize: 13, height: 18 / 13, color: p.textSubtle),
              ),
            ),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: RegText.secondary(context).copyWith(
                  fontSize: 13,
                  height: 18 / 13,
                  fontWeight: FontWeight.w600,
                  color: tone?.color(p) ?? p.text,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const RegRule({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Divider(height: 1, thickness: 1, color: context.palette.border),
  );
}

class const TotalLine({
  super.key,
  required final String label,
  required final String amount,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    spacing: 8,
    children: [
      Flexible(child: Text(label, style: RegText.strong(context))),
      Flexible(
        child: Text(
          amount,
          textAlign: TextAlign.end,
          style: RegText.amount(context),
        ),
      ),
    ],
  );
}

class const BadgeText({
  super.key,
  required final String label,
  required final RegTone tone,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Text(label, style: RegText.badge(context, tone));
}

class const RegSection({
  super.key,
  required final String title,
  final Widget? trailing,
  final bool rule = true,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final heading = Semantics(
      header: true,
      child: Text(title, style: RegText.section(context)),
    );
    final line = Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: rule
              ? ColoredBox(
                  color: p.background,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: heading,
                  ),
                )
              : heading,
        ),
        if (trailing case final trailing?)
          rule
              ? ColoredBox(
                  color: p.background,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: trailing,
                  ),
                )
              : trailing,
      ],
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 14, 2, 0),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 26),
        child: rule
            ? Stack(
                alignment: Alignment.center,
                children: [
                  Divider(height: 1, thickness: 1, color: p.border),
                  line,
                ],
              )
            : line,
      ),
    );
  }
}

class const QuickIcon({
  super.key,
  required final IconData icon,
  required final String tooltip,
  required final VoidCallback? onPressed,
  final Color? color,
  final double size = 18,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      label: tooltip,
      excludeSemantics: true,
      child: Tooltip(
        message: tooltip,
        child: InkResponse(
          onTap: onPressed,
          radius: 22,
          child: SizedBox.square(
            dimension: AppSpacing.control,
            child: Icon(
              icon,
              size: size,
              color: onPressed == null
                  ? p.textSubtle.withValues(alpha: .5)
                  : (color ?? p.textMuted),
            ),
          ),
        ),
      ),
    );
  }
}

class const QuickActions({
  super.key,
  required final List<Widget> actions,
  final Widget? leading,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (leading != null)
        Expanded(
          child: Align(alignment: Alignment.centerLeft, child: leading),
        )
      else
        const Spacer(),
      ...actions,
    ],
  );
}

class const LateMark({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'En retard',
    child: Icon(
      RentIcons.alert,
      size: 18,
      color: RegTone.warning.color(context.palette),
    ),
  );
}

class const Stat3({
  super.key,
  required final String label,
  required final String value,
  final RegTone? tone,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          Text(label, style: RegText.tertiary(context)),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: RegText.secondary(context).copyWith(
                fontSize: 13,
                height: 18 / 13,
                fontWeight: FontWeight.w700,
                color: tone?.color(context.palette) ?? context.palette.text,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class const RegEmpty({
  super.key,
  required final IconData icon,
  required final String title,
  required final String message,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
      child: Semantics(
        container: true,
        child: Column(
          spacing: 6,
          children: [
            ExcludeSemantics(
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.primarySoft,
                ),
                child: Icon(icon, size: 32, color: p.primary),
              ),
            ),
            Text(
              title,
              textAlign: TextAlign.center,
              style: RegText.strong(context).copyWith(fontSize: 15),
            ),
            Text(
              message,
              textAlign: TextAlign.center,
              style: RegText.secondary(context),
            ),
          ],
        ),
      ),
    );
  }
}

class const RegNote({super.key, required final String text})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 6,
    children: [
      Icon(RentIcons.info, size: 14, color: context.palette.textSubtle),
      Expanded(child: Text(text, style: RegText.secondary(context))),
    ],
  );
}

class const RegError({super.key, required final String text})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(text, style: RegText.error(context)),
  );
}

class const ProgressLine({super.key, required final int percent})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      label: '$percent % payé',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: LinearProgressIndicator(
          value: percent.clamp(0, 100) / 100,
          minHeight: 6,
          color: p.primary,
          backgroundColor: p.primarySoft,
        ),
      ),
    );
  }
}

class const SummaryRow({
  super.key,
  required final int count,
  required final String label,
  required final String amount,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Stat3(label: 'Résultats', value: '$count'),
          Stat3(label: label, value: amount, tone: RegTone.success),
        ],
      ),
    );
  }
}
