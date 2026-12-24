import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/routes/app_routes.dart';
import '../../core/routes/route_args.dart';
import '../../core/routes/route_pages.dart';
import '../../core/routes/router_manager.dart';
import '../../core/widgets/planche/planche.dart';
import '../agency/services/agency_access_service.dart';
import '../auth/viewmodels/session_viewmodel.dart';
import '../auth/widgets/session_gate.dart';
import '../profiles/models/profile_space.dart';
import '../profiles/viewmodels/profiles_viewmodel.dart';
import 'models/messaging_scope.dart';
import 'screens/messages_page_screen.dart';
import 'screens/messages_screen.dart';
import 'screens/new_conversation_screen.dart';
import 'screens/thread_screen.dart';
import 'services/threads_service.dart';
import 'viewmodels/thread_viewmodel.dart';

Widget messagesTab() => const MessagesScreen();

Widget? messagesPage(String? name, Object? arguments) => switch (name) {
  RouteName.agencyMessages => const MessagesPageScreen(),
  RouteName.newConversation => _scoped(
    (scope) => scope.canCompose,
    (scope) => NewConversationScreen(
      scope: scope,
      kind: arguments is ThreadKind ? arguments : null,
      leaseId: arguments is ResourceArgs && arguments.isValid
          ? arguments.id
          : null,
    ),
  ),
  RouteName.conversation => resourcePage(
    arguments,
    (id) => _scoped(
      (_) => true,
      (scope) => ChangeNotifierProvider(
        key: ValueKey('${scope.key}|$id'),
        create: (context) => ThreadViewModel(
          context.read<ThreadsService>(),
          ThreadsEndpoint(scope),
          id,
          loadRole: scope.isStaff
              ? () async => (await context.read<AgencyAccessService>().access(
                  scope.organizationId ?? '',
                )).role
              : null,
        )..load(),
        child: const ThreadScreen(),
      ),
    ),
  ),
  _ => null,
};

/// Les écrans de fil dépendent du profil actif : sans conversation pour ce
/// profil, l'écran le dit au lieu de réclamer une API qui n'existe pas.
Widget _scoped(
  bool Function(MessagingScope scope) allowed,
  Widget Function(MessagingScope scope) build,
) => Builder(
  builder: (context) {
    final profiles = context.watch<ProfilesViewModel>();
    final signedIn = context.watch<SessionViewModel>().isSignedIn;
    final scope = MessagingScope.of(ProfileSpace.of(profiles.active));
    if (signedIn && scope != null && allowed(scope)) return build(scope);
    return PlancheScaffold(
      title: 'Conversation',
      body: SessionGate(
        signedOutMessage: 'Connectez-vous pour consulter vos messages.',
        builder: (context, _) => Padding(
          padding: const EdgeInsets.only(top: 30),
          child: Column(
            children: [
              const PlancheEmpty(
                icon: PlancheIcons.bubbleLeftFill,
                title: 'Conversation indisponible',
                message: 'Ce profil n’a pas accès à cette conversation. Changez de profil depuis l’onglet Messages.',
              ),
              PlancheTextButton(
                label: 'Retour aux messages',
                onPressed: () =>
                    RouterManager.go(Navigator.of(context), RouteName.messages),
              ),
            ],
          ),
        ),
      ),
    );
  },
);
