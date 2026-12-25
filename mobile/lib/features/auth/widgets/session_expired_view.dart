import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/utils/initials.dart';
import '../models/app_user.dart';
import '../viewmodels/session_viewmodel.dart';
import 'auth_blocks.dart';
import 'auth_buttons.dart';
import 'auth_scaffold.dart';
import 'auth_style.dart';
import 'auth_top_bar.dart';
import 'require_sign_in.dart';

class const SessionExpiredPage({super.key, required final AppUser user})
    extends StatefulWidget {
  @override
  State<SessionExpiredPage> createState() => _SessionExpiredPageState();
}

class _SessionExpiredPageState() extends State<SessionExpiredPage> {
  bool _why = false;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionViewModel>();
    if (session.isSignedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).maybePop();
      });
    }
    return PopScope(canPop: session.isSignedIn, child: _body(context));
  }

  Widget _body(BuildContext context) {
    return AuthScaffold(
      header: const AuthTopBar(title: 'eGuardImmo', titleInset: 12),
      centered: true,
      children: [
        AuthCenteredHeader(
          icon: AuthIcons.clockAlert,
          warning: true,
          title: 'Votre session a expiré',
          lines: const [
            AuthSubText(
              'Pour votre sécurité, une session a une durée limitée. Reconnectez-vous pour reprendre là où vous en étiez.',
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AuthColors.card,
                  shape: BoxShape.circle,
                  border: Border.all(color: AuthColors.warnBorder),
                ),
                child: Text(
                  initialsOf(widget.user.name),
                  style: AuthText.avatar,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.user.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AuthText.label.copyWith(
                        fontSize: 14,
                        height: 20 / 14,
                        fontWeight: FontWeight.w600,
                        color: AuthColors.text,
                      ),
                    ),
                    Text(
                      widget.user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AuthText.sub,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_why)
          const AuthAlert(
            tone: AuthAlertTone.info,
            message: 'Une session web dure 12 heures au maximum, une connexion d’appareil 30 jours. Vos données restent enregistrées.',
          ),
        AuthButton(
          label: 'Me reconnecter',
          icon: AuthIcons.lock,
          iconFirst: true,
          onPressed: () => unawaited(requireSignIn(context)),
        ),
        AuthTextButton(
          label: 'Retour à l’accueil',
          wide: true,
          onPressed: () => unawaited(
            Navigator.pushNamedAndRemoveUntil<Object?>(
              context,
              RouteName.explore,
              (route) => false,
            ),
          ),
        ),
        AuthTextButton(
          label: _why ? 'Masquer' : 'Pourquoi cette déconnexion ?',
          wide: true,
          onPressed: () => setState(() => _why = !_why),
        ),
      ],
    );
  }
}
