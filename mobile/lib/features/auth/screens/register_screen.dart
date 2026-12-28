import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_config.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/services/url_opener.dart';
import '../models/auth_validation.dart';
import '../models/social_credential.dart';
import '../viewmodels/login_viewmodel.dart';
import '../viewmodels/register_viewmodel.dart';
import '../widgets/auth_blocks.dart';
import '../widgets/auth_buttons.dart';
import '../widgets/auth_exit.dart';
import '../widgets/auth_hero.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/auth_style.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/register_parts.dart';
import '../widgets/social_buttons.dart';
import 'two_factor_view.dart';

class const RegisterScreen({super.key}) extends StatefulWidget {
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState() extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _termsError;
  bool _terms = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit(RegisterViewModel viewModel) async {
    final nameError = AuthValidation.name(_name.text);
    final emailError = AuthValidation.email(_email.text);
    final passwordError = AuthValidation.password(_password.text);
    setState(() {
      _nameError = nameError;
      _emailError = emailError;
      _passwordError = passwordError;
      _termsError = _terms
          ? null
          : 'Acceptez les conditions d’utilisation pour continuer.';
    });
    if (nameError != null ||
        emailError != null ||
        passwordError != null ||
        !_terms) {
      return;
    }
    final done = await viewModel.submit(
      name: _name.text,
      email: _email.text,
      password: _password.text,
    );
    if (!mounted || !done) return;
    unawaited(
      Navigator.pushReplacementNamed<Object?, Object?>(
        context,
        RouteName.activation,
        arguments: EmailArgs(viewModel.registeredEmail!),
      ),
    );
  }

  Future<void> _social(LoginViewModel login, SocialProvider provider) async {
    await login.signInWithSocial(
      provider,
      registerAs: context.read<RegisterViewModel>().profile,
    );
    if (mounted && login.signedIn) {
      leaveAuthFlow(context, signedIn: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<RegisterViewModel>();
    final login = context.watch<LoginViewModel>();
    if (login.stage == LoginStage.twoFactor) {
      return TwoFactorView(
        viewModel: login,
        onSignedIn: () => leaveAuthFlow(context, signedIn: true),
        onBack: login.restart,
      );
    }
    final inviteOnly = viewModel.profile.inviteOnly;
    const config = AppConfig.current;
    const opener = UrlOpener();
    return AuthScaffold(
      header: AuthHero(
        large: false,
        onBack: () => unawaited(Navigator.maybePop(context)),
      ),
      children: [
        const AuthTitleBlock(
          title: 'Inscription',
          subtitle: 'Un seul compte pour tous vos espaces eGuardImmo.',
        ),
        ProfilePicker(selected: viewModel.profile, onChanged: viewModel.pick),
        if (inviteOnly)
          const AuthAlert(
            tone: AuthAlertTone.info,
            message: 'L’inscription locataire se fait uniquement sur invitation. Demandez à votre bailleur ou à votre agence de vous inviter, puis suivez le lien reçu par e-mail.',
          )
        else ...[
          AuthTextField(
            label: 'Nom et prénom',
            placeholder: 'Prénom Nom',
            controller: _name,
            icon: AuthIcons.person,
            errorText: _nameError ?? viewModel.fieldError('name'),
            keyboardType: TextInputType.name,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.name],
            textInputAction: TextInputAction.next,
            onChanged: (_) {
              if (_nameError != null) setState(() => _nameError = null);
            },
          ),
          AuthTextField(
            label: 'Adresse e-mail',
            placeholder: 'nom@exemple.fr',
            controller: _email,
            icon: AuthIcons.mail,
            errorText: _emailError ?? viewModel.fieldError('email'),
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next,
            onChanged: (_) {
              if (_emailError != null) setState(() => _emailError = null);
            },
          ),
          AuthTextField(
            label: 'Mot de passe',
            placeholder: 'Votre mot de passe',
            controller: _password,
            icon: AuthIcons.lock,
            password: true,
            errorText: _passwordError ?? viewModel.fieldError('password'),
            autocorrect: false,
            autofillHints: const [AutofillHints.newPassword],
            textInputAction: TextInputAction.done,
            onChanged: (_) {
              if (_passwordError != null) {
                setState(() => _passwordError = null);
              }
            },
          ),
          TermsRow(
            accepted: _terms,
            errorText: _termsError,
            onChanged: (value) => setState(() {
              _terms = value;
              _termsError = null;
            }),
            onTerms: () => unawaited(opener.open(Uri.parse(config.termsUrl))),
            onPrivacy: () =>
                unawaited(opener.open(Uri.parse(config.privacyUrl))),
          ),
          if (viewModel.error != null) AuthAlert(message: viewModel.error!),
          if (login.error != null) AuthAlert(message: login.error!),
          AuthButton(
            label: 'Créer mon compte',
            loading: viewModel.busy,
            onPressed: () => unawaited(_submit(viewModel)),
          ),
          SocialButtons(
            verb: 'S’inscrire avec',
            showVerb: false,
            isAvailable: login.isSocialAvailable,
            busy: viewModel.busy || login.busy,
            onPressed: (provider) => unawaited(_social(login, provider)),
          ),
        ],
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 2,
          children: [
            Text('Vous avez déjà un compte ?', style: AuthText.alt),
            AuthTextButton(
              label: 'Connexion',
              small: true,
              bold: true,
              onPressed: () => unawaited(
                Navigator.pushReplacementNamed<Object?, Object?>(
                  context,
                  RouteName.login,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
