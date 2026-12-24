import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_palette.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/app_sheet.dart';
import 'reg_fields.dart';
import 'reg_parts.dart';
import 'reg_style.dart';

void showRentToast(BuildContext context, String message) {
  final p = context.palette;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.text,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        content: Row(
          spacing: 8,
          children: [
            Icon(RentIcons.checkCircle, size: 20, color: p.background),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: p.background,
                  fontSize: 13,
                  height: 18 / 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
}

class const MenuAction({
  required final IconData icon,
  required final String label,
  required final VoidCallback onTap,
  final bool danger = false,
}) {}

Future<void> showMenuSheet(
  BuildContext context, {
  required String title,
  required List<MenuAction> actions,
}) async {
  final chosen = await showAppSheet<MenuAction>(
    context,
    builder: (sheetContext) => _MenuSheet(title: title, actions: actions),
  );
  chosen?.onTap();
}

class const _MenuSheet({
  required final String title,
  required final List<MenuAction> actions,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      label: 'Actions',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontSize: 17, height: 24 / 17),
              ),
            ),
          ),
          for (final action in actions)
            InkWell(
              onTap: () => Navigator.of(context).pop(action),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Row(
                  spacing: 12,
                  children: [
                    Icon(
                      action.icon,
                      size: 20,
                      color: action.danger ? p.onDangerSoft : p.textSubtle,
                    ),
                    Expanded(
                      child: Text(
                        action.label,
                        style: TextStyle(
                          fontSize: 15,
                          color: action.danger ? p.onDangerSoft : p.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          InkWell(
            onTap: () => Navigator.of(context).pop(),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Row(
                spacing: 12,
                children: [
                  Icon(RentIcons.close, size: 20, color: p.textSubtle),
                  Text(
                    'Fermer',
                    style: TextStyle(fontSize: 15, color: p.textMuted),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<String?> askCancellationReason(
  BuildContext context, {
  required String title,
  required String message,
  String label = 'Motif de l’annulation',
  String placeholder = 'Ex. erreur de saisie, bail transféré…',
}) => showDialog<String>(
  context: context,
  builder: (_) => _ReasonDialog(
    title: title,
    message: message,
    label: label,
    placeholder: placeholder,
  ),
);

class const _ReasonDialog({
  required final String title,
  required final String message,
  required final String label,
  required final String placeholder,
}) extends StatefulWidget {
  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState() extends State<_ReasonDialog> {
  final _controller = TextEditingController();
  bool _invalid = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirm() {
    final reason = _controller.text.trim();
    if (reason.length < 2) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.of(context).pop(reason);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Dialog(
      backgroundColor: p.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Semantics(
              header: true,
              child: Row(
                spacing: 8,
                children: [
                  Icon(RentIcons.alertDialog, size: 23, color: p.onDangerSoft),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: TextStyle(
                        fontSize: 18,
                        height: 24 / 18,
                        fontWeight: FontWeight.w600,
                        color: p.onDangerSoft,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              widget.message,
              style: RegText.secondary(context)
                  .copyWith(fontSize: 13, height: 18 / 13, color: p.textMuted),
            ),
            FieldLabel(text: widget.label, required: true),
            RegBoxedInput(
              controller: _controller,
              hint: widget.placeholder,
              semanticLabel: widget.label,
              maxLength: 255,
              invalid: _invalid,
              onChanged: (_) {
                if (_invalid) setState(() => _invalid = false);
              },
            ),
            if (_invalid)
              const RegError(
                text: 'Indiquez un motif de 2 caractères minimum.',
              ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Retour'),
                  ),
                ),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: p.danger,
                      foregroundColor: p.onDanger,
                    ),
                    onPressed: _confirm,
                    child: const Text('Confirmer'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
