import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/services/url_opener.dart';
import '../viewmodels/resend_viewmodel.dart';
import '../widgets/auth_blocks.dart';
import '../widgets/auth_buttons.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/auth_style.dart';
import '../widgets/auth_top_bar.dart';
import '../widgets/resend_section.dart';

class const ResetSentScreen({super.key, required final String email})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final resend = context.watch<ResendViewModel>();
    return AuthScaffold(
      header: AuthTopBar(
        title: 'Vérification',
        onBack: () => unawaited(
          Navigator.pushReplacementNamed<Object?, Object?>(
            context,
            RouteName.forgotPassword,
          ),
        ),
      ),
      toast: const ResendToast(),
      children: [
        AuthCenteredHeader(
          icon: AuthIcons.mailDot,
          title: 'Vérifiez vos e-mails',
          lines: [
            const AuthSubText('Si un compte correspond à l’adresse'),
            AuthMail(email),
            const AuthSubText(
              'un lien de réinitialisation vient de lui être envoyé. Cette réponse est identique pour toute adresse.',
            ),
          ],
        ),
        const AuthNote(
          text: 'Le lien est valable 60 minutes et ne s’utilise qu’une fois.',
        ),
        if (resendHasAlert(resend))
          const ResendAlerts(
            limitMessage: 'Trop de demandes. Réessayez dans quelques minutes.',
          ),
        AuthButton(
          label: 'Ouvrir le lien reçu',
          onPressed: () =>
              unawaited(const UrlOpener().open(Uri(scheme: 'mailto'))),
        ),
        const ResendButton(),
        Center(
          child: AuthTextButton(
            label: 'Retour à la connexion',
            onPressed: () => unawaited(
              Navigator.pushReplacementNamed<Object?, Object?>(
                context,
                RouteName.login,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
