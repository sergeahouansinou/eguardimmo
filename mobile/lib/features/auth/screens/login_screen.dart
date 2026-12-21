import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../models/auth_validation.dart';
import '../models/social_credential.dart';
import '../viewmodels/login_viewmodel.dart';
import '../widgets/auth_blocks.dart';
import '../widgets/auth_buttons.dart';
import '../widgets/auth_exit.dart';
import '../widgets/auth_hero.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/auth_style.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/locale_footer.dart';
import '../widgets/social_buttons.dart';
import 'two_factor_view.dart';

class const LoginScreen({super.key}) extends StatefulWidget {
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState() extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _emailError;
  String? _passwordError;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit(LoginViewModel viewModel) async {
    final emailError = AuthValidation.email(_email.text);
    final passwordError = AuthValidation.password(_password.text);
    setState(() {
      _emailError = emailError;
      _passwordError = passwordError;
    });
    if (emailError != null || passwordError != null) return;
    await viewModel.submitCredentials(_email.text, _password.text);
    _finish(viewModel);
  }

  Future<void> _social(
    LoginViewModel viewModel,
    SocialProvider provider,
  ) async {
    await viewModel.signInWithSocial(provider);
    _finish(viewModel);
  }

  void _finish(LoginViewModel viewModel) {
    if (mounted && viewModel.signedIn) leaveAuthFlow(context, signedIn: true);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LoginViewModel>();
    if (viewModel.stage == LoginStage.twoFactor) {
      return TwoFactorView(
        viewModel: viewModel,
        onSignedIn: () => leaveAuthFlow(context, signedIn: true),
        onBack: viewModel.restart,
      );
    }
    return AuthScaffold(
      header: AuthHero(onBack: () => leaveAuthFlow(context, signedIn: false)),
      footer: const LocaleFooter(),
      children: [
        const AuthTitleBlock(
          gap: 2,
          title: 'Bon retour parmi nous',
          subtitle: 'Connectez-vous pour retrouver vos biens et vos loyers.',
        ),
        AuthTextField(
          label: 'Adresse e-mail',
          placeholder: 'nom@exemple.fr',
          controller: _email,
          icon: AuthIcons.mail,
          errorText: _emailError,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          autofillHints: const [AutofillHints.username, AutofillHints.email],
          textInputAction: TextInputAction.next,
          onChanged: (_) {
            if (_emailError != null) setState(() => _emailError = null);
          },
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthTextField(
              label: 'Mot de passe',
              placeholder: 'Votre mot de passe',
              controller: _password,
              icon: AuthIcons.lock,
              password: true,
              errorText: _passwordError,
              autocorrect: false,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              onChanged: (_) {
                if (_passwordError != null) {
                  setState(() => _passwordError = null);
                }
              },
              onSubmitted: (_) => unawaited(_submit(viewModel)),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: AuthTextButton(
                label: 'Mot de passe oublié ?',
                small: true,
                onPressed: () => unawaited(
                  Navigator.pushNamed<Object?>(
                    context,
                    RouteName.forgotPassword,
                  ),
                ),
              ),
            ),
          ],
        ),
        if (viewModel.error != null) AuthAlert(message: viewModel.error!),
        AuthButton(
          label: 'Se connecter',
          icon: AuthIcons.arrow,
          loading: viewModel.busy,
          onPressed: () => unawaited(_submit(viewModel)),
        ),
        SocialButtons(
          verb: 'Continuer avec',
          isAvailable: viewModel.isSocialAvailable,
          busy: viewModel.busy,
          onPressed: (provider) => unawaited(_social(viewModel, provider)),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 2,
          children: [
            Text('Pas encore de compte ?', style: AuthText.alt),
            AuthTextButton(
              label: 'Créer un compte',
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
