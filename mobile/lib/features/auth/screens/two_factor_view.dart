import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/utils/api_error_text.dart';
import '../viewmodels/login_viewmodel.dart';
import '../widgets/auth_blocks.dart';
import '../widgets/auth_buttons.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/auth_style.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/auth_top_bar.dart';
import '../widgets/code_cells.dart';

enum _Method() {
  app,
  recovery,
  email,
}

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
  _Method _method = _Method.app;
  String? _backupError;
  String? _codeError;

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
    final recovery = _method == _Method.recovery;
    final value = recovery ? _backup.text : _code.text;
    if (recovery) {
      if (value.trim().isEmpty) {
        setState(() => _backupError = 'Le code de secours est requis.');
        return;
      }
    } else if (value.length != 6) {
      setState(() => _codeError = 'Saisissez les 6 chiffres du code.');
      return;
    }
    await widget.viewModel.submitCode(
      value,
      recovery: recovery,
      email: _method == _Method.email,
    );
    if (!mounted) return;
    if (widget.viewModel.signedIn) {
      widget.onSignedIn();
    } else {
      _code.clear();
    }
  }

  void _show(_Method method) {
    widget.viewModel.clearError();
    setState(() {
      _method = method;
      _backupError = null;
      _codeError = null;
      _code.clear();
      _backup.clear();
    });
  }

  Future<void> _requestEmailCode() async {
    final previous = widget.viewModel.emailDelivery;
    final sent = await widget.viewModel.requestEmailCode();
    if (!mounted || !sent) return;
    final delivery = widget.viewModel.emailDelivery;
    if (delivery != null && !identical(delivery, previous)) {
      _remaining = delivery.expiresIn;
    }
    _show(_Method.email);
  }

  String get _explanation {
    switch (_method) {
      case _Method.app:
        return 'Saisissez le code affiché par votre application d’authentification.';
      case _Method.recovery:
        return 'Saisissez l’un des codes de secours remis à l’activation de la double authentification.';
      case _Method.email:
        final seconds = widget.viewModel.emailDelivery?.expiresIn ?? 0;
        return 'Saisissez le code envoyé à l’adresse e-mail de votre compte. Il est valable ${ApiErrorText.waitLabel(seconds)}.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    final recovery = _method == _Method.recovery;
    final email = _method == _Method.email;
    final wait = viewModel.emailWait;
    final waitLabel = ApiErrorText.waitLabel(wait);
    final blocked = wait > 0 && viewModel.emailDelivery == null;
    if (_remaining == 0 || viewModel.challengeExpired) {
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
          lines: [AuthSubText(_explanation)],
        ),
        if (recovery)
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
                invalid: (_codeError ?? viewModel.error) != null,
                onCompleted: (_) {
                  if (_codeError != null) setState(() => _codeError = null);
                  unawaited(_submit());
                },
              ),
              if (_codeError ?? viewModel.error case final message?)
                AuthFieldError(message),
            ],
          ),
        AuthButton(
          label: 'Valider',
          loading: viewModel.busy,
          onPressed: () => unawaited(_submit()),
        ),
        Column(
          children: [
            if (email)
              AuthTextButton(
                label: wait > 0
                    ? 'Renvoyer dans $waitLabel'
                    : 'Renvoyer le code',
                icon: AuthIcons.refresh,
                onPressed: viewModel.busy || wait > 0
                    ? null
                    : () => unawaited(_requestEmailCode()),
              ),
            if (_method != _Method.app)
              AuthTextButton(
                label: 'Utiliser le code de l’application',
                onPressed: viewModel.busy ? null : () => _show(_Method.app),
              ),
            if (!recovery)
              AuthTextButton(
                label: 'Utiliser un code de secours',
                onPressed: viewModel.busy
                    ? null
                    : () => _show(_Method.recovery),
              ),
            if (!email)
              AuthTextButton(
                label: blocked
                    ? 'Code par e-mail dans $waitLabel'
                    : 'Recevoir un code par e-mail',
                icon: AuthIcons.mail,
                onPressed: viewModel.busy || blocked
                    ? null
                    : () => unawaited(_requestEmailCode()),
              ),
          ],
        ),
        AuthNote(
          centered: true,
          text: 'Cette vérification expire dans $_clock.',
        ),
      ],
    );
  }
}
