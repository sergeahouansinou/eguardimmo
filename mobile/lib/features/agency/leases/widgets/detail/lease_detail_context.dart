import '../../models/lease_detail.dart';
import '../../models/lease_tenancy.dart';

typedef LeaseOpen = Future<void> Function(
  String route, {
  Object? arguments,
  bool reload,
});

/// Ce qu'un onglet du contrat a besoin de savoir pour se dessiner.
class const LeaseDetailContext({
  required final LeaseView view,
  required final LeaseExtras? extras,
  required final DateTime today,
  required final bool team,
  required final LeaseOpen open,
}) {
  Lease get lease => view.lease;
  LeaseTenancy? get tenancy => extras?.tenancy;
}
