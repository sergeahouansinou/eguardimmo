import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_config.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/app_tab.dart';
import '../../../core/routes/page_routes.dart';
import '../../../core/routes/router_manager.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/inline_message.dart';
import '../../../core/widgets/nav_tile.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../../auth/models/app_user.dart';
import '../../auth/viewmodels/session_viewmodel.dart';
import '../../auth/widgets/session_gate.dart';
import '../../notifications/widgets/notification_bell.dart';
import '../widgets/user_avatar.dart';

class const AccountScreen({
  super.key,
  required final AppConfig config,
  final String fallbackRoute = RouteName.explore,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SubPageScaffold(
      title: 'Compte',
      fallbackRoute: fallbackRoute,
      action: const NotificationBell(),
      body: SessionGate(
        signedOutMessage: 'Connectez-vous pour accéder à votre compte.',
        builder: (context, user) => _AccountBody(user: user, config: config),
      ),
    );
  }
}

class const _AccountBody({
  required final AppUser user,
  required final AppConfig config,
}) extends StatefulWidget {
  @override
  State<_AccountBody> createState() => _AccountBodyState();
}

class _AccountBodyState() extends State<_AccountBody> {
  bool _signingOut = false;

  Future<void> _signOut() async {
    final messenger = ScaffoldMessenger.of(context);
    final session = context.read<SessionViewModel>();
    setState(() => _signingOut = true);
    final revoked = await session.signOut();
    if (!revoked) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Déconnecté sur cet appareil, mais la révocation de la session n’a pas pu être confirmée.',
          ),
        ),
      );
    }
    if (mounted) setState(() => _signingOut = false);
  }

  void _open(String route) => Navigator.pushNamed<Object?>(context, route);

  bool get _inTravelerSpace {
    final route = ModalRoute.of(context);
    return route is ShellRoute && route.space == AppSpace.general;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = widget.user;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screenGutter).copyWith(
        bottom: AppSpacing.screenGutter + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        Row(
          children: [
            UserAvatar(name: user.name, avatarPath: user.avatarPath),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.xs,
                children: [
                  Text(user.name, style: theme.textTheme.titleLarge),
                  Text(
                    user.email,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: context.palette.textMuted,
                    ),
                  ),
                  StatusPill(
                    label: user.emailVerified
                        ? 'E-mail vérifié'
                        : 'E-mail à vérifier',
                    tone: user.emailVerified
                        ? PillTone.success
                        : PillTone.warning,
                  ),
                ],
              ),
            ),
          ],
        ),
        if (!user.emailVerified) ...[
          const SizedBox(height: AppSpacing.lg),
          const InlineMessage(
            tone: PillTone.warning,
            message: 'Confirmez votre adresse e-mail pour utiliser les favoris, demander une visite ou réserver.',
          ),
        ],
        const SizedBox(height: AppSpacing.section),
        if (_inTravelerSpace) ...[
          const SectionLabel(title: 'Mes activités'),
          RuledGroup(
            children: [
              NavTile(
                icon: Icons.calendar_month_outlined,
                title: 'Mes séjours',
                subtitle: 'Réservations à venir et passées',
                onTap: () =>
                    RouterManager.go(Navigator.of(context), RouteName.stays),
              ),
              NavTile(
                icon: Icons.history_rounded,
                title: 'Historique des réservations',
                subtitle: 'Toutes vos réservations',
                onTap: () => _open(RouteName.accountBookingHistory),
              ),
              NavTile(
                icon: Icons.hourglass_empty_rounded,
                title: 'Réservations à payer',
                subtitle: 'Paiements à finaliser',
                onTap: () => _open(RouteName.accountBookingsToPay),
              ),
              NavTile(
                icon: Icons.visibility_outlined,
                title: 'Historique des visites',
                subtitle: 'Vos demandes de visite',
                onTap: () => _open(RouteName.accountVisitHistory),
              ),
              NavTile(
                icon: Icons.credit_card_outlined,
                title: 'Mes paiements',
                subtitle: 'Paiements en ligne et statuts',
                onTap: () => _open(RouteName.accountPayments),
              ),
              NavTile(
                icon: Icons.chat_bubble_outline_rounded,
                title: 'Messages',
                subtitle: 'Conversations et support',
                onTap: () =>
                    RouterManager.go(Navigator.of(context), RouteName.messages),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.section),
        ],
        const SectionLabel(title: 'Mon compte'),
        RuledGroup(
          children: [
            NavTile(
              icon: Icons.person_outline_rounded,
              title: 'Profil',
              subtitle: 'Nom, photo, e-mail et téléphone',
              onTap: () => _open(RouteName.accountProfile),
            ),
            NavTile(
              icon: Icons.shield_outlined,
              title: 'Sécurité',
              subtitle: 'Mot de passe, double authentification, appareils',
              onTap: () => _open(RouteName.accountSecurity),
            ),
            NavTile(
              icon: Icons.notifications_none_rounded,
              title: 'Notifications',
              subtitle: 'Centre de notifications et préférences',
              onTap: () => _open(RouteName.notifications),
            ),
            NavTile(
              icon: Icons.language_rounded,
              title: 'Langue et affichage',
              subtitle: 'Langue, affichage des listes',
              onTap: () => _open(RouteName.accountDisplay),
            ),
            NavTile(
              icon: Icons.lock_outline_rounded,
              title: 'Données personnelles',
              subtitle: 'Export, suppression du compte',
              onTap: () => _open(RouteName.accountPrivacy),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.section),
        const SectionLabel(title: 'Aide'),
        RuledGroup(
          children: [
            NavTile(
              icon: Icons.support_agent_rounded,
              title: 'Aide et support',
              subtitle: 'Mes demandes d’assistance, contact, conditions',
              onTap: () => _open(RouteName.accountHelp),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.section),
        AppButton(
          label: 'Se déconnecter',
          style: AppButtonStyle.dangerOutline,
          expanded: true,
          loading: _signingOut,
          onPressed: _signOut,
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Version ${widget.config.appVersion}',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}
