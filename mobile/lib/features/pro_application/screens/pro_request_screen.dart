import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/router_manager.dart';
import '../../../core/widgets/planche/planche.dart';
import '../../account/widgets/account_scroll.dart';
import '../../account/widgets/planche_session_gate.dart';
import '../../profiles/viewmodels/profiles_viewmodel.dart';
import '../../profiles/widgets/profile_menu_button.dart';
import '../models/pro_application.dart';
import '../viewmodels/pro_request_viewmodel.dart';
import '../widgets/request/request_hero.dart';
import '../widgets/request/request_sections.dart';
import '../widgets/request/request_timeline.dart';

/// Maquette 56 : « Ma demande Pro », en cours, rejetée ou approuvée.
class const ProRequestScreen({super.key}) extends StatelessWidget {
  static const title = 'Ma demande Pro';
  static const unavailable =
      'Votre espace n’est pas encore disponible. Réessayez dans un instant.';

  @override
  Widget build(BuildContext context) {
    return PlancheSessionGate(
      title: title,
      signedOutMessage: 'Connectez-vous pour suivre votre demande.',
      builder: (context, _) => const _RequestView(),
    );
  }
}

class const _RequestView() extends StatelessWidget {
  Future<void> _open(
    BuildContext context,
    ProfilesViewModel profiles,
    ProApplication application, [
    String? route,
  ]) async {
    final navigator = Navigator.of(context);
    await profiles.load();
    final id = 'org:${application.organizationId}';
    final matches = profiles.profiles.where((profile) => profile.id == id);
    if (matches.isEmpty) {
      if (context.mounted) {
        showPlancheToast(context, ProRequestScreen.unavailable, warning: true);
      }
      return;
    }
    final profile = matches.first;
    profiles.select(profile);
    RouterManager.go(navigator, route ?? homeOfProfile(profile.kind));
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ProRequestViewModel>();
    final profiles = context.read<ProfilesViewModel>();
    return PlancheScaffold(
      title: ProRequestScreen.title,
      body: PlancheLoadBody<ProRequestData>(
        state: viewModel.state,
        onRetry: viewModel.load,
        isEmpty: (data) => data.application == null,
        emptyBuilder: (context) => Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 12,
              children: [
                const PlancheEmpty(
                  icon: PlancheIcons.briefcaseFill,
                  title: 'Aucune demande',
                  message:
                      'Vous n’avez pas encore demandé d’espace professionnel.',
                ),
                PlancheButton(
                  label: 'Devenir Pro',
                  icon: PlancheIcons.arrowRight,
                  onPressed: () =>
                      Navigator.of(context)
                          .pushNamed<Object?>(RouteName.proDiscovery),
                ),
              ],
            ),
          ),
        ),
        builder: (context, data) {
          final application = data.application!;
          return AccountScroll(
            onRefresh: viewModel.load,
            children: [
              RequestHero(
                key: ValueKey(application.status),
                application: application,
                onHome: () =>
                    RouterManager.go(Navigator.of(context), RouteName.explore),
                onCorrect: () => Navigator.of(context).pushNamed<Object?>(
                  RouteName.proAssistant,
                  arguments: application,
                ),
                onEnter: () => _open(context, profiles, application),
              ),
              const PlancheSectionHeader(title: 'Suivi du dossier'),
              RequestTimeline(application: application),
              if (application.isRejected && application.issues.isNotEmpty)
                RequestIssues(issues: application.issues),
              if (application.isApproved)
                RequestApproved(
                  application: application,
                  onStep: (route) =>
                      _open(context, profiles, application, route),
                ),
            ],
          );
        },
      ),
    );
  }
}
