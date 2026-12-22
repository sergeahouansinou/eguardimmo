import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/reauth/guarded_write.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/widgets/planche/planche.dart';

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
}) => showPlancheSheet<void>(
  context,
  title: restrict ? 'Restreindre la contrepartie' : 'Rétablir la contrepartie',
  subtitle: restrict
      ? 'Toutes les conversations de cette fiche passent en lecture : la contrepartie peut les relire, sans ouvrir de fil ni répondre.'
      : 'La contrepartie pourra de nouveau ouvrir des fils et répondre.',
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

  final _reason = TextEditingController();
  final _days = TextEditingController(text: '$_maxDays');
  bool _busy = false;
  bool _attempted = false;
  bool _twoFactorMissing = false;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    _days.dispose();
    super.dispose();
  }

  bool get _reasonValid => _reason.text.trim().length >= 5;

  bool get _daysValid {
    final days = int.tryParse(_days.text.trim());
    return days != null && days >= 1 && days <= _maxDays;
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _attempted = true);
    if (widget.restrict && !(_reasonValid && _daysValid)) return;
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
    return PlancheSheetPanel(
      children: [
        if (widget.restrict) ...[
          PlancheField(
            label: 'Motif',
            placeholder: 'Ex. Messages répétés hors sujet',
            controller: _reason,
            isRequired: true,
            multiline: true,
            maxLength: 500,
            error: _attempted && !_reasonValid
                ? 'Le motif compte au moins 5 caractères'
                : null,
            onChanged: (_) => setState(() {}),
          ),
          PlancheField(
            label: 'Durée en jours',
            placeholder: 'De 1 à $_maxDays',
            controller: _days,
            isRequired: true,
            keyboardType: TextInputType.number,
            error: _attempted && !_daysValid
                ? 'Indiquez une durée de 1 à $_maxDays jours'
                : null,
            onChanged: (_) => setState(() {}),
          ),
        ],
        if (_error case final message?)
          PlancheNote(
            icon: PlancheIcons.exclamationmarkCircle,
            tone: PlancheTone.danger,
            text: message,
          ),
        if (_twoFactorMissing)
          PlancheGhostButton(
            label: 'Activer la double authentification',
            expanded: true,
            onPressed: _openTwoFactor,
          ),
        PlancheButton(
          label: widget.restrict ? 'Restreindre' : 'Rétablir',
          expanded: true,
          loading: _busy,
          onPressed: _submit,
        ),
      ],
    );
  }
}
