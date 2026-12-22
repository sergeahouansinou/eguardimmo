import 'package:flutter/material.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/widgets/planche/planche.dart';
import '../models/messaging_scope.dart';
import 'new_staff_conversation.dart';
import 'new_tenant_conversation.dart';

/// Contenu de « Nouvelle conversation » selon le profil : l'équipe cherche un
/// destinataire, le locataire écrit à l'agence de son bail.
class const NewConversationContent({
  super.key,
  required final MessagingScope scope,
  required final ValueChanged<String> onCreated,
  required final VoidCallback onCancel,
  final ThreadKind? kind,
  final String? leaseId,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => scope.isStaff
      ? NewStaffConversation(
          scope: scope,
          kind: kind,
          onCreated: onCreated,
          onCancel: onCancel,
        )
      : NewTenantConversation(
          scope: scope,
          leaseId: leaseId,
          onCreated: onCreated,
          onCancel: onCancel,
        );
}

/// Ouvre la feuille « Nouvelle conversation » ; la conversation créée
/// s'ouvre ensuite.
Future<void> openNewConversation(
  BuildContext context, {
  required MessagingScope scope,
  ThreadKind? kind,
  String? leaseId,
}) async {
  final navigator = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final id = await showPlancheSheet<String>(
    context,
    title: 'Nouvelle conversation',
    builder: (sheet) => NewConversationContent(
      scope: scope,
      kind: kind,
      leaseId: leaseId,
      onCreated: (id) => Navigator.of(sheet).pop(id),
      onCancel: () => Navigator.of(sheet).pop(),
    ),
  );
  if (id == null || !navigator.mounted) return;
  messenger.clearSnackBars();
  if (context.mounted) showPlancheToast(context, 'Conversation démarrée');
  await navigator.pushNamed<Object?>(
    RouteName.conversation,
    arguments: ResourceArgs(id),
  );
}
