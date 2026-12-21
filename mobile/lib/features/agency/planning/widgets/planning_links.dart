import 'package:flutter/material.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/services/api_exception.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../models/portfolio.dart';
import '../services/planning_lookup_service.dart';

/// Ouvre la fiche d'un bien ou d'un bail depuis son identifiant : la fiche
/// est lue sur le serveur, un échec s'affiche en message.
class const PlanningLinks({
  required final PlanningLookupService lookup,
  required final String organization,
}) {
  Future<void> openProperty(BuildContext context, String id) =>
      _open<AgencyProperty>(
        context,
        () => lookup.property(organization, id),
        RouteName.agencyProperty,
        ItemArgs.new,
      );

  Future<void> openLease(BuildContext context, String id) => _open<AgencyLease>(
    context,
    () => lookup.lease(organization, id),
    RouteName.agencyLease,
    ItemArgs.new,
  );

  Future<void> _open<T extends Object>(
    BuildContext context,
    Future<T> Function() read,
    String route,
    ItemArgs<T> Function(T item) wrap,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      final item = await read();
      await navigator.pushNamed<Object?>(route, arguments: wrap(item));
    } on ApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(ApiErrorText.of(error))));
    } on FormatException {
      messenger.showSnackBar(
        const SnackBar(content: Text('Fiche illisible. Réessayez plus tard.')),
      );
    }
  }
}

String reminderLabel(int? minutes) => switch (minutes) {
  60 => '1 heure avant',
  1440 => '1 jour avant',
  null => 'Aucun',
  _ => '$minutes minutes avant',
};
