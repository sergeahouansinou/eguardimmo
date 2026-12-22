import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_radius.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_sheet.dart';
import 'choice_parts.dart';
import 'invoicing_icons.dart';

/// Confirmation brève d'une action réussie, au-dessus du pied de l'écran.
void showInvoicingToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const ExcludeSemantics(
              child: Icon(InvoicingIcons.toast, size: AppSpacing.icon),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
}

class const MenuAction({
  required final IconData icon,
  required final String label,
  required final VoidCallback onSelected,
  final bool danger = false,
}) {}

/// Feuille d'actions d'une ligne : titre, puis une action par ligne et
/// « Fermer ». L'action choisie s'exécute une fois la feuille fermée.
Future<void> showActionMenu(
  BuildContext context, {
  required String title,
  required List<MenuAction> actions,
}) async {
  final chosen = await showAppSheet<VoidCallback>(
    context,
    builder: (sheet) {
      final theme = Theme.of(sheet);
      final p = sheet.palette;
      Widget row(
        IconData icon,
        String label,
        Color color,
        VoidCallback onTap,
      ) => InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              ExcludeSemantics(
                child: Icon(icon, size: AppSpacing.icon, color: color),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyLarge?.copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      );
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: theme.textTheme.titleLarge),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final action in actions)
            row(
              action.icon,
              action.label,
              action.danger ? p.onDangerSoft : p.text,
              () => Navigator.of(sheet).pop(action.onSelected),
            ),
          row(
            InvoicingIcons.close,
            'Fermer',
            p.textMuted,
            () => Navigator.of(sheet).pop(),
          ),
        ],
      );
    },
  );
  chosen?.call();
}

/// Boîte de dialogue de décision. Renvoie le motif saisi (vide si aucun motif
/// n'est demandé) quand l'utilisateur confirme, null s'il revient en arrière.
Future<String?> showDecisionDialog(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String message,
  required String confirmLabel,
  bool danger = false,
  String? reasonLabel,
  String? reasonHint,
}) => showDialog<String>(
  context: context,
  builder: (_) => _DecisionDialog(
    icon: icon,
    title: title,
    message: message,
    confirmLabel: confirmLabel,
    danger: danger,
    reasonLabel: reasonLabel,
    reasonHint: reasonHint,
  ),
);

class const _DecisionDialog({
  required final IconData icon,
  required final String title,
  required final String message,
  required final String confirmLabel,
  required final bool danger,
  final String? reasonLabel,
  final String? reasonHint,
}) extends StatefulWidget {
  @override
  State<_DecisionDialog> createState() => _DecisionDialogState();
}

class _DecisionDialogState() extends State<_DecisionDialog> {
  final _reason = TextEditingController();
  bool _invalid = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _confirm() {
    final text = _reason.text.trim();
    if (widget.reasonLabel != null && text.length < 2) {
      return setState(() => _invalid = true);
    }
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final accent = widget.danger ? p.onDangerSoft : p.text;
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: SingleChildScrollView(
          child: Semantics(
            scopesRoute: true,
            explicitChildNodes: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    ExcludeSemantics(
                      child: Icon(widget.icon, size: 22, color: accent),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          widget.title,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: accent,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(widget.message, style: theme.textTheme.bodyMedium),
                if (widget.reasonLabel case final label?) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text('$label *', style: theme.textTheme.labelMedium),
                  const SizedBox(height: AppSpacing.xs),
                  TextField(
                    controller: _reason,
                    minLines: 2,
                    maxLines: 4,
                    maxLength: 255,
                    buildCounter: (
                      context, {
                      required currentLength,
                      required isFocused,
                      required maxLength,
                    }) => null,
                    onChanged: (_) {
                      if (_invalid) setState(() => _invalid = false);
                    },
                    decoration: InputDecoration(
                      hintText: widget.reasonHint,
                      errorText: _invalid
                          ? 'Indiquez un motif de 2 caractères minimum.'
                          : null,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                SplitActions(
                  left: AppButton(
                    label: 'Retour',
                    style: AppButtonStyle.outline,
                    expanded: true,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  right: AppButton(
                    label: widget.confirmLabel,
                    style: widget.danger
                        ? AppButtonStyle.danger
                        : AppButtonStyle.primary,
                    expanded: true,
                    onPressed: _confirm,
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

class const DockAction({
  required final IconData icon,
  required final String label,
  required final VoidCallback onPressed,
  final bool danger = false,
}) {}

/// Pied d'écran : actions secondaires (icône au-dessus du libellé) de part
/// et d'autre de l'action principale ; elles passent à la ligne plutôt que
/// de déborder.
class const InvoicingDock({
  super.key,
  final Widget? primary,
  final List<DockAction> leading = const [],
  final List<DockAction> trailing = const [],
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final actions = [...leading, ...trailing];
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = AppSpacing.sm;
        final all = actions.length + (primary == null ? 0 : 1);
        final side = primary == null
            ? (constraints.maxWidth - gap * (all - 1)) / all
            : 76.0;
        final primaryWidth =
            constraints.maxWidth - actions.length * (side + gap);
        final primaryFits = primaryWidth >= 140;
        Widget action(DockAction a) => SizedBox(
          width: side,
          child: _DockButton(action: a),
        );
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final a in leading) action(a),
            if (primary != null)
              SizedBox(
                width: primaryFits ? primaryWidth : constraints.maxWidth,
                child: primary,
              ),
            for (final a in trailing) action(a),
          ],
        );
      },
    );
  }
}

class const _DockButton({required final DockAction action})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = action.danger ? p.onDangerSoft : p.link;
    return Semantics(
      button: true,
      label: action.label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        onTap: action.onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.control),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(action.icon, size: 18, color: color),
              Text(
                action.label,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: color, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Action principale du pied d'écran : bouton plein, icône puis libellé.
class const AppDockButton({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          ExcludeSemantics(child: Icon(icon, size: 18)),
          const SizedBox(width: AppSpacing.sm - AppSpacing.xxs),
        ],
        Flexible(child: Text(label, maxLines: 2, textAlign: TextAlign.center)),
      ],
    ),
  );
}
