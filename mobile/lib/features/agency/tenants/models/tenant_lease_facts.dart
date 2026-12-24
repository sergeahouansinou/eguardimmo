import '../../../../core/models/money.dart';
import '../../leases/models/lease_labels.dart';
import 'tenancy.dart';
import 'tenant_detail.dart';

/// Ce que la fiche affiche d'un bail : type, dates, loyer et charges en vigueur.
class const TenantLeaseFacts(final TenantLease source) {
  TenancyLine get line => source.line;

  String get title => line.unitLabel ?? line.reference;

  String? get regime {
    final lease = source.lease;
    return lease == null ? null : LeaseLabels.regime(lease.summary.regimeKey);
  }

  DateTime get start => source.lease?.summary.startsOn ?? line.since;

  DateTime? get end => source.lease?.summary.endDate ?? line.endDate;

  Money? _amount(bool Function(String? key) match) {
    final lease = source.lease;
    if (lease == null) return null;
    for (final term in lease.terms) {
      if (term.inForce && match(term.component.semanticKey)) return term.amount;
    }
    return null;
  }

  Money? get rent => _amount((key) => key == 'rent');

  Money? get charges => _amount((key) => key == 'charges');

  String? get propertyId => source.lease?.summary.mainUnit?.propertyId;

  String? get unitReference => source.lease?.summary.mainUnit?.reference;

  String get priceLine {
    final parts = [
      ?regime,
      if (rent != null)
        charges == null ? rent!.text : '${rent!.text} + ${charges!.text} ch.',
    ];
    return parts.join(' · ');
  }
}

extension TenantLeases on TenantDetail {
  List<TenantLease> get ownLeases => [
    for (final lease in leases)
      if (lease.line.role == LeaseRole.tenant) lease,
  ];

  TenantLease? get liveLease {
    for (final lease in ownLeases) {
      if (lease.line.isLive) return lease;
    }
    return null;
  }

  TenantLease? get currentLease => liveLease ?? ownLeases.firstOrNull;
}
