import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/reauth/guarded_write.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/inline_message.dart';

typedef MuteSubmit = Future<GuardedOutcome> Function(
  BuildContext context,
  int days,
  String reason,
);

/// Restriction de la contrepartie (ou son rétablissement) : motif et durée,
/// puis écriture sous preuve d'identité. Sans double authentification, le
/// serveur refuse (`two_factor_required`) : la feuille y conduit.
Future<void> showMuteSheet(
  BuildContext context, {
  required bool restrict,
  required MuteSubmit submit,
}) => showAppSheet<void>(
  context,
  builder: (_) => _MuteSheet(restrict: restrict, submit: submit),
);

class const _MuteSheet({
  required final bool restrict,
  required final MuteSubmit submit,
}) extends StatefulWidget {
  @override
  State<_MuteSheet> createState() => _MuteSheetState();
}

class _MuteSheetState() extends State<_MuteSheet> {
  static const twoFactorCode = 'two_factor_required';
  static const _maxDays = 30;

  final _form = GlobalKey<FormState>();
  final _reason = TextEditingController();
  final _days = TextEditingController(text: '$_maxDays');
  bool _busy = false;
  bool _twoFactorMissing = false;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    _days.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
      _twoFactorMissing = false;
    });
    final outcome = await widget.submit(
      context,
      int.tryParse(_days.text.trim()) ?? _maxDays,
      _reason.text.trim(),
    );
    if (!mounted) return;
    switch (outcome) {
      case GuardedDone():
        Navigator.of(context).pop();
      case GuardedCancelled():
        setState(() => _busy = false);
      case GuardedRefused(:final message, :final code):
        setState(() {
          _busy = false;
          _twoFactorMissing = code == twoFactorCode;
          _error = _twoFactorMissing
              ? 'Cette action demande la double authentification. Activez-la dans la sécurité de votre compte, puis réessayez.'
              : message;
        });
    }
  }

  void _openTwoFactor() {
    final navigator = Navigator.of(context)..pop();
    unawaited(navigator.pushNamed<Object?>(RouteName.accountTwoFactor));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final restrict = widget.restrict;
    return Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              restrict
                  ? 'Restreindre la contrepartie'
                  : 'Rétablir la contrepartie',
              style: theme.textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            restrict
                ? 'Toutes les conversations de cette fiche passent en lecture : la contrepartie peut les relire, sans ouvrir de fil ni répondre.'
                : 'La contrepartie pourra de nouveau ouvrir des fils et répondre.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: context.palette.textMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (restrict) ...[
            AppTextField(
              label: 'Motif',
              placeholder: 'Ex. Messages répétés hors sujet',
              controller: _reason,
              maxLines: 3,
              maxLength: 500,
              keyboardType: TextInputType.multiline,
              validator: (value) => (value?.trim().length ?? 0) < 5
                  ? 'Le motif compte au moins 5 caractères'
                  : null,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Durée en jours',
              placeholder: 'De 1 à $_maxDays',
              controller: _days,
              keyboardType: TextInputType.number,
              validator: (value) {
                final days = int.tryParse(value?.trim() ?? '');
                return days == null || days < 1 || days > _maxDays
                    ? 'Indiquez une durée de 1 à $_maxDays jours'
                    : null;
              },
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (_error case final message?) ...[
            InlineMessage(message: message),
            const SizedBox(height: AppSpacing.md),
          ],
          if (_twoFactorMissing) ...[
            AppButton(
              label: 'Activer la double authentification',
              style: AppButtonStyle.outline,
              expanded: true,
              onPressed: _openTwoFactor,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          AppButton(
            label: restrict ? 'Restreindre' : 'Rétablir',
            expanded: true,
            loading: _busy,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
