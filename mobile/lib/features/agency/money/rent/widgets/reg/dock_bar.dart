import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_palette.dart';
import '../../../../../../core/theme/app_spacing.dart';

class const DockAction({
  required final String label,
  required final IconData icon,
  required final VoidCallback? onPressed,
  final bool loading = false,
  final bool muted = false,
}) {}

class const DockBar({
  super.key,
  required final DockAction primary,
  final List<DockAction> secondary = const [],
  final DockAction? danger,
  final Widget? lead,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final alone = secondary.isEmpty && danger == null && lead == null;
    final many = secondary.length + (danger == null ? 0 : 1) > 1;
    final button = _PrimaryButton(
      action: primary,
      height: alone ? 50 : 40,
      compact: many,
    );
    if (alone) return button;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: .86),
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(25),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          spacing: 2,
          children: [
            ?lead,
            for (final action in secondary)
              Flexible(flex: 0, child: _StackedButton(action: action)),
            Expanded(child: button),
            if (danger != null)
              Flexible(
                flex: 0,
                child: _StackedButton(action: danger!, danger: true),
              ),
          ],
        ),
      ),
    );
  }
}

class const _PrimaryButton({
  required final DockAction action,
  required final double height,
  required final bool compact,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SizedBox(
      height: height,
      child: FilledButton(
        onPressed: action.loading ? null : action.onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: p.onPrimary,
          padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(height / 2),
          ),
          textStyle: TextStyle(
            fontSize: compact ? 13 : 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        child: action.loading
            ? SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: p.onPrimary,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 6,
                children: [
                  if (!compact) Icon(action.icon, size: 18),
                  Flexible(
                    child: Text(
                      action.label,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class const _StackedButton({
  required final DockAction action,
  final bool danger = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = danger ? p.onDangerSoft : p.onPrimarySoft;
    final enabled = action.onPressed != null && !action.muted;
    return Semantics(
      button: true,
      enabled: enabled,
      label: action.label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: action.onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: 64,
            maxWidth: 92,
            minHeight: AppSpacing.control,
          ),
          child: Opacity(
            opacity: enabled ? 1 : .45,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(action.icon, size: 16, color: color),
                Text(
                  action.label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    height: 12 / 11,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
