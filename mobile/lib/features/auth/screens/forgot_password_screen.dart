import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../models/auth_validation.dart';
import '../viewmodels/forgot_password_viewmodel.dart';
import '../widgets/auth_blocks.dart';
import '../widgets/auth_buttons.dart';
import '../widgets/auth_hero.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/auth_style.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/auth_top_bar.dart';

class const ForgotPasswordScreen({super.key}) extends StatefulWidget {
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState() extends State<ForgotPasswordScreen> {
  final _email = TextEditingController();
  String? _emailError;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit(ForgotPasswordViewModel viewModel) async {
    final error = AuthValidation.email(_email.text);
    setState(() => _emailError = error);
    if (error != null) return;
    final done = await viewModel.submit(_email.text);
    if (!mounted || !done) return;
    unawaited(
      Navigator.pushReplacementNamed<Object?, Object?>(
        context,
        RouteName.resetSent,
        arguments: EmailArgs(viewModel.sentTo!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ForgotPasswordViewModel>();
    return AuthScaffold(
      header: AuthTopBar(onBack: () => unawaited(Navigator.maybePop(context))),
      topPadding: 28,
      children: [
        const Center(child: AuthLogoMark()),
        const Padding(
          padding: EdgeInsets.only(top: 12, bottom: 8),
          child: AuthTitleBlock(
            big: true,
            title: 'Mot de passe oublié',
            subtitle: 'Indiquez l’adresse e-mail de votre compte. Nous vous enverrons un lien pour choisir un nouveau mot de passe.',
          ),
        ),
        AuthTextField(
          label: 'Email',
          placeholder: 'ex : nom@exemple.fr',
          controller: _email,
          icon: AuthIcons.mail,
          errorText: _emailError ?? viewModel.fieldError('email'),
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          autofillHints: const [AutofillHints.username, AutofillHints.email],
          textInputAction: TextInputAction.done,
          onChanged: (_) {
            if (_emailError != null) setState(() => _emailError = null);
          },
          onSubmitted: (_) => unawaited(_submit(viewModel)),
        ),
        if (viewModel.error != null)
          AuthAlert(
            tone: viewModel.rateLimited
                ? AuthAlertTone.info
                : AuthAlertTone.error,
            message: viewModel.error!,
          ),
        AuthButton(
          label: 'Envoyer le lien',
          loading: viewModel.busy,
          onPressed: () => unawaited(_submit(viewModel)),
        ),
        const AuthOrDivider(),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 2,
          children: [
            Text('Pas encore de compte ?', style: AuthText.alt),
            AuthTextButton(
              label: 'Inscription',
              small: true,
              bold: true,
              onPressed: () => unawaited(
                Navigator.pushReplacementNamed<Object?, Object?>(
                  context,
                  RouteName.register,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
