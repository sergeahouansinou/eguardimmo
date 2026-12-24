import '../../documents/models/library_document.dart';
import '../../recovery/models/debtor_account.dart';
import 'tenancy.dart';
import 'tenant_party.dart';
import 'tenant_rent.dart';
import 'tenant_summary.dart';

/// Tout ce que la fiche d'un locataire affiche, chargé d'un bloc : un échec
/// partiel n'est jamais présenté comme une fiche complète.
class const TenantDetail({
  required final TenantProfile profile,
  required final List<TenantLease> leases,
  required final List<TenantInstallment> installments,
  required final List<TenantPayment> payments,
  required final TenantAccess access,
  required final String currency,
  final DebtorAccount? account,
  final List<LibraryDocument>? documents,
}) {
  TenantState get state =>
      TenantState.of([for (final lease in leases) lease.line]);

  int get leasesCount => leases.length;
}
