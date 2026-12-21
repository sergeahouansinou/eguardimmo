import 'dart:async';

import 'package:flutter/material.dart';

import '../viewmodels/login_viewmodel.dart';
import '../widgets/auth_blocks.dart';
import '../widgets/auth_buttons.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/auth_style.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/auth_top_bar.dart';
import '../widgets/code_cells.dart';

class const TwoFactorView({
  super.key,
  required final LoginViewModel viewModel,
  required final VoidCallback onSignedIn,
  required final VoidCallback onBack,
  final Duration lifetime = const Duration(minutes: 5),
}) extends StatefulWidget {
  @override
  State<TwoFactorView> createState() => _TwoFactorViewState();
}

class _TwoFactorViewState() extends State<TwoFactorView> {
  final _code = TextEditingController();
  final _backup = TextEditingController();
  Timer? _timer;
  late int _remaining = widget.lifetime.inSeconds;
  bool _recovery = false;
  String? _backupError;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_remaining > 0) _remaining -= 1;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    _backup.dispose();
    super.dispose();
  }

  String get _clock {
    final minutes = (_remaining ~/ 60).toString().padLeft(2, '0');
    final seconds = (_remaining % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<void> _submit() async {
    final value = _recovery ? _backup.text : _code.text;
    if (_recovery) {
      if (value.trim().isEmpty) {
        setState(() => _backupError = 'Le code de secours est requis.');
        return;
      }
    } else if (value.length != 6) {
      return;
    }
    await widget.viewModel.submitCode(value, recovery: _recovery);
    if (!mounted) return;
    if (widget.viewModel.signedIn) {
      widget.onSignedIn();
    } else {
      _code.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    if (_remaining == 0) {
      return AuthScaffold(
        header: AuthTopBar(title: 'Vérification', onBack: widget.onBack),
        children: [
          AuthCenteredHeader(
            icon: AuthIcons.clockAlert,
            warning: true,
            topPadding: 24,
            title: 'Vérification expirée',
            lines: const [
              AuthSubText('Reprenez la connexion depuis le début.'),
            ],
          ),
          AuthButton(label: 'Reprendre la connexion', onPressed: widget.onBack),
        ],
      );
    }
    return AuthScaffold(
      header: AuthTopBar(title: 'Vérification', onBack: widget.onBack),
      children: [
        AuthCenteredHeader(
          icon: AuthIcons.shield,
          title: 'Vérification en deux étapes',
          lines: [
            AuthSubText(
              _recovery
                  ? 'Saisissez l’un des codes de secours remis à l’activation de la double authentification.'
                  : 'Saisissez le code affiché par votre application d’authentification.',
            ),
          ],
        ),
        if (_recovery)
          AuthTextField(
            label: 'Code de secours',
            placeholder: 'xxxxx-xxxxx',
            controller: _backup,
            icon: AuthIcons.link,
            hint: 'Chaque code de secours ne fonctionne qu’une fois.',
            errorText: _backupError ?? viewModel.error,
            autocorrect: false,
            autofillHints: const [AutofillHints.oneTimeCode],
            textInputAction: TextInputAction.done,
            onChanged: (_) {
              if (_backupError != null) setState(() => _backupError = null);
            },
            onSubmitted: (_) => unawaited(_submit()),
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AuthFieldLabel('Code à 6 chiffres'),
              const SizedBox(height: 4),
              CodeCells(
                controller: _code,
                label: 'Code à 6 chiffres',
                invalid: viewModel.error != null,
                onCompleted: (_) => unawaited(_submit()),
              ),
              if (viewModel.error != null) AuthFieldError(viewModel.error!),
            ],
          ),
        AuthButton(
          label: 'Valider',
          loading: viewModel.busy,
          onPressed: () => unawaited(_submit()),
        ),
        Center(
          child: AuthTextButton(
            label: _recovery
                ? 'Utiliser le code de l’application'
                : 'Utiliser un code de secours',
            onPressed: viewModel.busy
                ? null
                : () => setState(() {
                    _recovery = !_recovery;
                    _backupError = null;
                    _code.clear();
                    _backup.clear();
                  }),
          ),
        ),
        AuthNote(
          centered: true,
          text: 'Cette vérification expire dans $_clock.',
        ),
      ],
    );
  }
}
