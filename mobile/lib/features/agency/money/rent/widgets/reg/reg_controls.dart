import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_palette.dart';
import '../../../../../../core/theme/app_spacing.dart';
import 'reg_style.dart';

class const RegSearchField({
  super.key,
  required final TextEditingController controller,
  required final String hint,
  required final String label,
  required final ValueChanged<String> onChanged,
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
      child: SizedBox(
        height: AppSpacing.control,
        child: Row(
          children: [
            const SizedBox(width: 12),
            ExcludeSemantics(
              child: Icon(RentIcons.search, size: 18, color: p.textSubtle),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                label: label,
                textField: true,
                child: TextField(
                  controller: controller,
                  onChanged: onChanged,
                  textInputAction: TextInputAction.search,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(fontSize: 15),
                  decoration: InputDecoration(
                    hintText: hint,
                    isCollapsed: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintStyle: TextStyle(color: p.textSubtle),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
        ),
      ),
    );
  }
}

class const FilterButton({
  super.key,
  required final int active,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      label: active > 0 ? 'Filtres, $active actifs' : 'Filtres',
      excludeSemantics: true,
      child: Tooltip(
        message: 'Filtres',
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Material(
              color: p.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(color: p.border),
              ),
              child: InkWell(
                customBorder: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                onTap: onPressed,
                child: SizedBox.square(
                  dimension: AppSpacing.control,
                  child: Icon(RentIcons.filter, size: 20, color: p.primary),
                ),
              ),
            ),
            if (active > 0)
              Positioned(
                top: -4,
                right: -4,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 16),
                  height: 16,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: p.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$active',
                    style: TextStyle(
                      color: p.onPrimary,
                      fontSize: 11,
                      height: 1,
                      fontWeight: FontWeight.w700,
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

class const EqualTabs({
  super.key,
  required final List<String> labels,
  required final int selected,
  required final ValueChanged<int> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.navBackground,
        border: Border(bottom: BorderSide(color: p.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == selected,
                  child: InkWell(
                    onTap: () => onChanged(i),
                    child: SizedBox(
                      height: 44,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Text(
                            labels[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(
                                  fontSize: 14,
                                  fontWeight: i == selected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: i == selected ? p.text : p.textSubtle,
                                ),
                          ),
                          if (i == selected)
                            Positioned(
                              left: 16,
                              right: 16,
                              bottom: 0,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: p.primary,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                                child: const SizedBox(height: 2),
                              ),
                            ),
                        ],
                      ),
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

class const StatusSelect<T>({
  super.key,
  required final List<({String label, T value})> options,
  required final T selected,
  required final ValueChanged<T> onChanged,
  final String semanticLabel = 'Filtrer par statut',
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final index = options.indexWhere((o) => o.value == selected);
    final isSet = index > 0;
    final current = options[index < 0 ? 0 : index].label;
    final tone = isSet ? p.onPrimarySoft : p.text;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 168),
      child: Semantics(
        label: '$semanticLabel : $current',
        button: true,
        excludeSemantics: true,
        child: PopupMenuButton<T>(
          tooltip: semanticLabel,
          onSelected: onChanged,
          color: p.surface,
          surfaceTintColor: Colors.transparent,
          position: PopupMenuPosition.under,
          offset: const Offset(0, 6),
          constraints: const BoxConstraints(minWidth: 190, maxWidth: 280),
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: p.border),
          ),
          itemBuilder: (context) => [
            for (final option in options)
              PopupMenuItem<T>(
                value: option.value,
                height: 44,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        option.label,
                        style: TextStyle(
                          fontSize: 14,
                          color: option.value == selected
                              ? p.onPrimarySoft
                              : p.text,
                          fontWeight: option.value == selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                    if (option.value == selected)
                      Icon(RentIcons.check, size: 16, color: p.primary),
                  ],
                ),
              ),
          ],
          child: Container(
            height: AppSpacing.control,
            padding: const EdgeInsets.fromLTRB(12, 0, 8, 0),
            decoration: BoxDecoration(
              color: p.surface,
              border: Border.all(color: isSet ? p.primary : p.border),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Flexible(
                  child: Text(
                    current,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      height: 18 / 13,
                      fontWeight: FontWeight.w600,
                      color: tone,
                    ),
                  ),
                ),
                Icon(
                  RentIcons.chevronDown,
                  size: 13,
                  color: isSet ? p.primary : p.textSubtle,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const RegSegment({
  super.key,
  required final List<String> labels,
  required final int selected,
  required final ValueChanged<int> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surfaceMuted,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Row(
          spacing: 2,
          children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == selected,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => onChanged(i),
                    child: Container(
                      height: 36,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: i == selected ? p.surface : null,
                        border: i == selected
                            ? Border.all(color: p.border)
                            : null,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        labels[i],
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.1,
                          fontWeight: i == selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: i == selected ? p.text : p.textMuted,
                        ),
                      ),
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

class const RegChip({
  super.key,
  required final String label,
  required final VoidCallback onPressed,
  final bool? selected,
  final RegTone? tone,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final on = selected ?? false;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.control),
        onTap: onPressed,
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? p.primarySoft : p.surface,
            border: Border.all(color: on ? p.primary : p.border),
            borderRadius: BorderRadius.circular(AppSpacing.control),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: on ? FontWeight.w600 : FontWeight.w500,
              color: on ? p.onPrimarySoft : (tone?.color(p) ?? p.textMuted),
            ),
          ),
        ),
      ),
    );
  }
}

class const RegChips({super.key, required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: 6, runSpacing: 6, children: children);
}

class const RegOptionRow({
  super.key,
  required final bool selected,
  required final VoidCallback onPressed,
  required final List<Widget> content,
  final Widget? trailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.control),
          child: Row(
            spacing: 10,
            children: [
              ExcludeSemantics(
                child: Icon(
                  selected ? RentIcons.checkRound : RentIcons.circle,
                  size: 20,
                  color: selected ? p.primary : p.textSubtle,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: content,
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}

enum RegButtonKind() {
  primary,
  outline,
  text,
  danger,
  dangerText,
}

class const RegButton({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
  final RegButtonKind kind = RegButtonKind.outline,
  final bool loading = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final (background, foreground, border) = switch (kind) {
      RegButtonKind.primary => (p.primary, p.onPrimary, Colors.transparent),
      RegButtonKind.danger => (p.danger, p.onDanger, Colors.transparent),
      RegButtonKind.outline => (Colors.transparent, p.text, p.borderStrong),
      RegButtonKind.text => (Colors.transparent, p.link, Colors.transparent),
      RegButtonKind.dangerText => (
        Colors.transparent,
        p.onDangerSoft,
        Colors.transparent,
      ),
    };
    return FilledButton(
      onPressed: loading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        disabledBackgroundColor: background.withValues(alpha: .5),
        disabledForegroundColor: foreground.withValues(alpha: .6),
        minimumSize: const Size(AppSpacing.control, AppSpacing.control),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.control),
          side: BorderSide(color: border),
        ),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      child: loading
          ? SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: foreground,
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                if (icon != null) Icon(icon, size: 16),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
    );
  }
}
