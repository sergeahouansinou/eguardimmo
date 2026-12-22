import '../../../../core/models/money.dart';
import '../../../../core/utils/formatters.dart';
import '../../inspections/models/inspection.dart';
import '../../inspections/models/inspection_row.dart';
import '../../money/rent/models/lease_balance.dart';
import 'lease_detail.dart';
import 'lease_enums.dart';
import 'lease_follow_up.dart';
import 'lease_regime.dart';

class const EndCheck({
  required final String label,
  required final String detail,
  required final bool ok,
});

/// Ce que la fin de bail lit en plus du bail : chaque source est absente
/// (null) quand elle n'a pas pu être lue, jamais remplacée par une valeur
/// plausible.
class const LeaseEndContext({
  required final Lease lease,
  required final LeaseBalance? balance,
  required final List<InspectionRow>? inspections,
  required final List<NoticeRequest>? requests,
  required final Regime? regime,
}) {
  List<EndCheck> get checks => [
    _signed,
    _requests,
    _balance,
    _inspection,
    _deposit,
  ];

  int get failedChecks => checks.where((check) => !check.ok).length;

  EndCheck get _signed => EndCheck(
    label: 'Bail signé et en cours',
    ok: lease.canOperate,
    detail: lease.canOperate
        ? (lease.signedOn == null
              ? lease.phase.label
              : 'Signé le ${Formatters.dateLong(lease.signedOn!)}')
        : 'Ce bail est ${lease.phase.label.toLowerCase()}',
  );

  EndCheck get _requests {
    const label = 'Aucun congé en cours de traitement';
    final all = requests;
    if (all == null) {
      return const EndCheck(
        label: label,
        ok: false,
        detail: 'Demandes de congé non vérifiables pour le moment',
      );
    }
    final pending = all
        .where(
          (request) =>
              request.leaseId == lease.id &&
              request.status == NoticeRequestStatus.submitted,
        )
        .length;
    return EndCheck(
      label: label,
      ok: pending == 0,
      detail: pending == 0
          ? 'Aucune demande du locataire en attente'
          : '$pending demande${pending > 1 ? 's' : ''} du locataire à traiter',
    );
  }

  EndCheck get _balance {
    const label = 'Solde du locataire réglé';
    final value = balance;
    if (value == null) {
      return const EndCheck(
        label: label,
        ok: false,
        detail: 'Solde non vérifiable pour le moment',
      );
    }
    final owed = value.balance.minor > 0;
    return EndCheck(
      label: label,
      ok: !owed,
      detail: owed
          ? 'Solde dû : ${value.balance.text}'
          : value.advance.minor > 0
          ? 'Réglé, avance de ${value.advance.text}'
          : 'Aucun solde dû',
    );
  }

  EndCheck get _inspection {
    const label = 'État des lieux de sortie validé';
    final rows = inspections;
    if (rows == null) {
      return const EndCheck(
        label: label,
        ok: false,
        detail: 'États des lieux non vérifiables pour le moment',
      );
    }
    final signed = rows
        .where((row) => row.kind == InspectionKind.exit && row.isSigned)
        .firstOrNull;
    return EndCheck(
      label: label,
      ok: signed != null,
      detail: signed == null
          ? 'Aucun état des lieux de sortie signé'
          : 'Signé, réalisé le ${Formatters.dateLong(signed.performedOn)}',
    );
  }

  EndCheck get _deposit {
    const label = 'Dépôt de garantie à restituer';
    final deposit = lease.deposit;
    if (deposit == null) {
      return const EndCheck(
        label: label,
        ok: true,
        detail: 'Aucun dépôt de garantie sur ce bail',
      );
    }
    final months = lease.jurisdictionData['deposit_return_months'];
    return EndCheck(
      label: label,
      ok: true,
      detail: months is int
          ? '${deposit.amount.text} à restituer sous $months mois après la remise des clés'
          : '${deposit.amount.text} à restituer après la remise des clés',
    );
  }

  /// Délai de préavis en mois pour la partie qui donne congé ; null quand le
  /// régime n'en prévoit pas ou que les règles n'ont pas pu être lues.
  int? noticeMonths(NoticeGivenBy by) {
    final defaults = regime?.defaults;
    if (defaults == null) return null;
    if (by == NoticeGivenBy.landlord) return defaults.landlordNoticeMonths;
    final data = lease.jurisdictionData;
    final reduced =
        data['tense_zone'] == true || data['tenant_notice_reason'] != null;
    return reduced ? 1 : defaults.tenantNoticeMonths;
  }

  bool get hasNoticeRecorded => lease.notice != null;

  Money? get monthlyTotal {
    final terms = [
      for (final term in lease.terms)
        if (term.inForce && !term.component.isDeposit) term,
    ];
    if (terms.isEmpty) return null;
    return Money(
      terms.fold(0, (sum, term) => sum + term.amount.minor),
      lease.currency,
    );
  }
}
