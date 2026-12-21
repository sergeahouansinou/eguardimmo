import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/routes/app_routes.dart';
import '../../core/routes/route_args.dart';
import '../../core/routes/route_pages.dart';
import '../../core/routes/router_manager.dart';
import '../../core/services/api_client.dart';
import '../../core/widgets/state_message.dart';
import '../agency/services/agency_access_service.dart';
import '../auth/viewmodels/session_viewmodel.dart';
import '../auth/widgets/session_gate.dart';
import '../profiles/models/profile_space.dart';
import '../profiles/viewmodels/profiles_viewmodel.dart';
import 'models/messaging_scope.dart';
import 'screens/messages_page_screen.dart';
import 'screens/messages_screen.dart';
import 'screens/new_staff_thread_screen.dart';
import 'screens/new_thread_screen.dart';
import 'screens/thread_screen.dart';
import 'services/compose_directory_service.dart';
import 'services/threads_service.dart';
import 'viewmodels/new_staff_thread_viewmodel.dart';
import 'viewmodels/new_thread_viewmodel.dart';
import 'viewmodels/thread_viewmodel.dart';

Widget messagesTab() => const MessagesScreen();

Widget? messagesPage(String? name, Object? arguments) => switch (name) {
  RouteName.agencyMessages => const MessagesPageScreen(),
  RouteName.newConversation => _scoped(
    (scope) => scope.canCompose,
    (scope) => scope.isStaff
        ? ChangeNotifierProvider(
            key: ValueKey('new|${scope.key}'),
            create: (context) => NewStaffThreadViewModel(
              context.read<ThreadsService>(),
              ComposeDirectoryService(context.read<ApiClient>()),
              ThreadsEndpoint(scope),
              initialKind: arguments is ThreadKind
                  ? arguments
                  : ThreadKind.tenant,
            )..start(),
            child: const NewStaffThreadScreen(),
          )
        : ChangeNotifierProvider(
            create: (context) => NewThreadViewModel(
              context.read<ThreadsService>(),
              ThreadsEndpoint(scope),
            )..load(),
            child: NewThreadScreen(
              leaseId: arguments is ResourceArgs && arguments.isValid
                  ? arguments.id
                  : null,
            ),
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
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: SessionGate(
          signedOutMessage: 'Connectez-vous pour consulter vos messages.',
          builder: (context, _) => StateMessage(
            icon: Icons.chat_bubble_outline_rounded,
            title: 'Conversation indisponible',
            message: 'Ce profil n’a pas accès à cette conversation. Changez de profil depuis l’onglet Messages.',
            actionLabel: 'Retour aux messages',
            onAction: () =>
                RouterManager.go(Navigator.of(context), RouteName.messages),
          ),
        ),
      ),
    );
  },
);
