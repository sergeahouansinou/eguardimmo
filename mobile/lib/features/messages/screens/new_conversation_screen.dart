import 'package:flutter/material.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/widgets/planche/planche.dart';
import '../models/messaging_scope.dart';
import '../widgets/new_conversation_sheet.dart';

/// « Nouvelle conversation » ouverte comme page (depuis l'accueil ou le bail
/// du locataire) : même contenu que la feuille de la boîte.
class const NewConversationScreen({
  super.key,
  required final MessagingScope scope,
  final ThreadKind? kind,
  final String? leaseId,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheScaffold(
      title: 'Nouvelle conversation',
      children: [
        NewConversationContent(
          scope: scope,
          kind: kind,
          leaseId: leaseId,
          onCancel: () => Navigator.of(context).maybePop(),
          onCreated: (id) => Navigator.of(context)
              .pushReplacementNamed<Object?, Object?>(
                RouteName.conversation,
                arguments: ResourceArgs(id),
              ),
        ),
      ],
    );
  }
}
