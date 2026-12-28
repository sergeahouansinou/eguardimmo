import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_config.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/router_manager.dart';
import '../../../core/widgets/inline_message.dart';
import '../../../core/widgets/status_pill.dart';
import '../../auth/models/app_user.dart';
import '../../auth/viewmodels/session_viewmodel.dart';
import '../../auth/widgets/session_gate.dart';
import '../../notifications/viewmodels/unread_count_viewmodel.dart';
import '../../profiles/models/app_profile.dart';
import '../../profiles/viewmodels/profiles_viewmodel.dart';
import '../../profiles/widgets/profile_menu_button.dart';
import '../../sebook/models/booking.dart';
import '../../sebook/viewmodels/bookings_viewmodel.dart';
import '../../sebook/widgets/home/home_header.dart';
import '../../sebook/widgets/home/home_style.dart';
import '../../sebook/widgets/home/home_toast.dart';
import '../../sebook/widgets/public/public_style.dart';
import '../widgets/traveler/account_profile_card.dart';
import '../widgets/traveler/account_rows.dart';
import '../widgets/traveler/account_style.dart';
import '../widgets/traveler/sign_out_dialog.dart';

/// Écran 30 : onglet Compte de l'espace voyageur. Les compteurs viennent des
/// ViewModels existants ; sans source (messages, invitations), aucune pastille
/// n'est affichée plutôt qu'une valeur inventée.
class const TravelerAccountScreen({super.key, required final AppConfig config})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HomeColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const HomeHeader(),
            Expanded(
              child: SessionGate(
                signedOutMessage: 'Connectez-vous pour accéder à votre compte.',
                builder: (context, user) =>
                    _Body(user: user, version: config.appVersion),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const _Body({required final AppUser user, required final String version})
    extends StatefulWidget {
  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState() extends State<_Body> {
  bool _signingOut = false;

  void _open(String route) => Navigator.pushNamed<Object?>(context, route);

  void _go(String route) => RouterManager.go(Navigator.of(context), route);

  Future<void> _signOut() async {
    if (_signingOut || !await confirmSignOut(context) || !mounted) return;
    final session = context.read<SessionViewModel>();
    final messenger = ScaffoldMessenger.of(context);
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

  Future<void> _refresh() async {
    await Future.wait([
      context.read<BookingsViewModel>().load(),
      context.read<UnreadCountViewModel>().load(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final unread = context.select<UnreadCountViewModel, int>(
      (viewModel) => viewModel.state.dataOrNull ?? 0,
    );
    final toPay = context.select<BookingsViewModel, int>(
      (viewModel) => [
        for (final booking in viewModel.state.dataOrNull ?? const <Booking>[])
          if (booking.status == BookingStatus.pendingPayment) booking,
      ].length,
    );
    final hasAgency = context.select<ProfilesViewModel, bool>(
      (viewModel) => viewModel.profiles.any(
        (profile) => profile.kind == ProfileKind.agency,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            PublicLayout.gutter,
            0,
            PublicLayout.gutter,
            10,
          ),
          child: Semantics(
            header: true,
            child: Text(
              'Compte',
              style: TextStyle(
                fontSize: 26,
                height: 32 / 26,
                fontWeight: FontWeight.w600,
                letterSpacing: -.52,
                color: HomeColors.text,
              ),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                PublicLayout.gutter,
                0,
                PublicLayout.gutter,
                14 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                const SizedBox(height: 4),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    if (!widget.user.emailVerified)
                      const InlineMessage(
                        tone: PillTone.warning,
                        message: 'Confirmez votre adresse e-mail pour utiliser les favoris, demander une visite ou réserver.',
                      ),
                    AccountProfileCard(
                      user: widget.user,
                      onTap: () => _open(RouteName.accountProfile),
                    ),
                    AccountGroup(
                      title: 'Mon espace',
                      rows: [
                        AccountRow(
                          icon: AccountIcons.profile,
                          label: 'Mon profil',
                          onTap: () => _open(RouteName.accountProfile),
                        ),
                        AccountRow(
                          icon: AccountIcons.messages,
                          label: 'Messages',
                          onTap: () => _go(RouteName.messages),
                        ),
                        AccountRow(
                          icon: AccountIcons.favorites,
                          label: 'Mes favoris',
                          onTap: () => _open(RouteName.favorites),
                        ),
                        AccountRow(
                          icon: AccountIcons.invitations,
                          label: 'Mes invitations',
                          onTap: () => _open(RouteName.invitations),
                        ),
                      ],
                    ),
                    AccountGroup(
                      title: 'Mes activités',
                      rows: [
                        AccountRow(
                          icon: AccountIcons.bookingHistory,
                          label: 'Historique des réservations',
                          onTap: () => _open(RouteName.accountBookingHistory),
                        ),
                        AccountRow(
                          icon: AccountIcons.toPay,
                          label: 'Réservations à payer',
                          semanticLabel: toPay > 0
                              ? 'Réservations à payer, $toPay à payer'
                              : null,
                          onTap: () => _open(RouteName.accountBookingsToPay),
                          trailing: toPay > 0
                              ? AccountTag(text: '$toPay à payer')
                              : null,
                        ),
                        AccountRow(
                          icon: AccountIcons.visits,
                          label: 'Historique des visites',
                          onTap: () => _open(RouteName.accountVisitHistory),
                        ),
                        AccountRow(
                          icon: AccountIcons.payments,
                          label: 'Paiements',
                          onTap: () => _open(RouteName.accountPayments),
                        ),
                      ],
                    ),
                    AccountGroup(
                      title: 'Notifications',
                      rows: [
                        AccountRow(
                          icon: AccountIcons.notifications,
                          label: 'Mes notifications',
                          semanticLabel: unread > 0
                              ? 'Mes notifications, $unread non lues'
                              : null,
                          onTap: () => _open(RouteName.notifications),
                          trailing: unread > 0
                              ? AccountCountBadge(count: unread)
                              : null,
                        ),
                        AccountRow(
                          icon: AccountIcons.preferences,
                          label: 'Préférences',
                          onTap: () =>
                              _open(RouteName.accountNotificationPrefs),
                        ),
                      ],
                    ),
                    AccountGroup(
                      title: 'Espace professionnel',
                      rows: [
                        if (hasAgency)
                          AccountRow(
                            icon: AccountIcons.agency,
                            label: 'Accéder à mon agence',
                            onTap: _openAgency,
                          ),
                        AccountRow(
                          icon: AccountIcons.switchSpace,
                          label: 'Changer d’espace',
                          onTap: () => openProfileMenu(context),
                        ),
                        AccountRow(
                          icon: AccountIcons.becomePro,
                          label: 'Devenir Pro',
                          onTap: () => _open(RouteName.proDiscovery),
                          trailing: const AccountProBadge(),
                        ),
                      ],
                    ),
                    AccountGroup(
                      title: 'Support et sécurité',
                      rows: [
                        AccountRow(
                          icon: AccountIcons.support,
                          label: 'Service client',
                          onTap: () => _open(RouteName.support),
                        ),
                        AccountRow(
                          icon: AccountIcons.password,
                          label: 'Changer mon mot de passe',
                          onTap: () => _open(RouteName.accountPassword),
                        ),
                        AccountRow(
                          icon: AccountIcons.settings,
                          label: 'Paramètres',
                          onTap: () => _open(RouteName.accountSettings),
                        ),
                        AccountRow(
                          icon: AccountIcons.about,
                          label: 'À propos de nous',
                          onTap: () => _open(RouteName.accountAbout),
                        ),
                      ],
                    ),
                    AccountDangerGroup(
                      signingOut: _signingOut,
                      onSignOut: _signOut,
                      onDelete: () => _open(RouteName.accountDeletion),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(0, 18, 0, 0),
                  child: Text(
                    'v${widget.version}',
                    textAlign: TextAlign.center,
                    style: PublicText.tiny,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _openAgency() {
    final profiles = context.read<ProfilesViewModel>();
    final agency = profiles.profiles
        .where((profile) => profile.kind == ProfileKind.agency)
        .firstOrNull;
    if (agency == null) {
      showHomeToast(
        context,
        'Aucun espace agence sur ce compte.',
        warning: true,
      );
      return;
    }
    profiles.select(agency);
    _go(RouteName.agencyHome);
  }
}
