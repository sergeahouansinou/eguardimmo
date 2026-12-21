import 'package:flutter/material.dart';

import '../services/api_exception.dart';
import '../theme/app_spacing.dart';
import '../utils/api_error_text.dart';
import '../widgets/app_choice_chip.dart';
import '../widgets/app_text_field.dart';
import '../widgets/form_sheet.dart';
import 'reauth_service.dart';

class const ReauthSheet({super.key, required final ReauthService service})
    extends StatefulWidget {
  @override
  State<ReauthSheet> createState() => _ReauthSheetState();
}

class _ReauthSheetState() extends State<ReauthSheet> {
  final _controller = TextEditingController();
  ReauthMethod _method = ReauthMethod.code;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _select(ReauthMethod method) => setState(() {
    _method = method;
    _error = null;
    _controller.clear();
  });

  Future<void> _submit() async {
    final value = _controller.text.trim();
    if (value.isEmpty || _busy) {
      setState(() => _error = 'Saisissez ${_label(_method).toLowerCase()}.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.service.prove(_method, value);
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.code == 'reauthentication_invalid'
            ? 'Information incorrecte ou déjà utilisée.'
            : ApiErrorText.of(error);
      });
    }
  }

  static String _label(ReauthMethod method) => switch (method) {
    ReauthMethod.code => 'Code à 6 chiffres',
    ReauthMethod.recoveryCode => 'Code de secours',
    ReauthMethod.password => 'Mot de passe',
  };

  static String _placeholder(ReauthMethod method) => switch (method) {
    ReauthMethod.code => '123456',
    ReauthMethod.recoveryCode => 'abcd-efgh-ijkl',
    ReauthMethod.password => 'Votre mot de passe',
  };

  @override
  Widget build(BuildContext context) {
    return FormSheet(
      title: 'Confirmez votre identité',
      submitLabel: _busy ? 'Vérification…' : 'Confirmer',
      error: _error,
      onSubmit: _submit,
      children: [
        Text(
          'Cette action sensible demande une confirmation récente.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final method in ReauthMethod.values)
              AppChoiceChip(
                label: _label(method),
                selected: method == _method,
                onSelected: () => _select(method),
              ),
          ],
        ),
        AppTextField(
          label: _label(_method),
          placeholder: _placeholder(_method),
          controller: _controller,
          obscureText: _method == ReauthMethod.password,
          keyboardType: _method == ReauthMethod.code
              ? TextInputType.number
              : TextInputType.text,
          textInputAction: TextInputAction.done,
        ),
      ],
    );
  }
}
