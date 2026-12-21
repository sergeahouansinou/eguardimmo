import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../viewmodels/resend_viewmodel.dart';
import '../widgets/auth_blocks.dart';
import '../widgets/auth_buttons.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/auth_style.dart';
import '../widgets/auth_top_bar.dart';
import '../widgets/resend_section.dart';

class const ActivationScreen({super.key, required final String email})
    extends StatelessWidget {
  static const steps = [
    'Ouvrez l’e-mail envoyé par eGuardImmo',
    'Touchez « Confirmer mon adresse »',
    'Revenez ici pour vous connecter',
  ];

  @override
  Widget build(BuildContext context) {
    final resend = context.watch<ResendViewModel>();
    void go(String route) => unawaited(
      Navigator.pushReplacementNamed<Object?, Object?>(context, route),
    );
    return AuthScaffold(
      header: AuthTopBar(
        title: 'Activation de compte',
        onBack: () => go(RouteName.register),
      ),
      toast: const ResendToast(),
      children: [
        AuthCenteredHeader(
          icon: AuthIcons.mailOpen,
          title: 'Confirmez votre adresse e-mail',
          lines: [
            const AuthSubText('Nous avons envoyé un lien de confirmation à'),
            AuthMail(email),
          ],
        ),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.transparent),
          ),
          child: Column(
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AuthColors.accentTint,
                        shape: BoxShape.circle,
                      ),
                      child: Text('${i + 1}', style: AuthText.stepNumber),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(steps[i], style: AuthText.step)),
                  ],
                ),
              ],
            ],
          ),
        ),
        const AuthNote(
          text: 'Le lien expire dans 60 minutes. Pensez à vérifier vos courriers indésirables.',
        ),
        if (resendHasAlert(resend))
          const ResendAlerts(
            limitMessage: 'Limite atteinte : réessayez dans 1 heure.',
          ),
        AuthButton(
          label: 'J’ai confirmé mon adresse',
          onPressed: () => go(RouteName.login),
        ),
        const ResendButton(),
        Center(
          child: AuthTextButton(
            label: 'Modifier l’adresse e-mail',
            onPressed: () => go(RouteName.register),
          ),
        ),
      ],
    );
  }
}
