import 'package:flutter/material.dart';

import '../../../../../core/models/money.dart';
import '../../../kit/kit_rows.dart';
import '../../../kit/kit_sections.dart';
import '../../../kit/kit_style.dart';
import '../../models/lease_detail.dart';
import '../detail/lease_detail_atoms.dart';
import '../detail/lease_detail_context.dart';

const _unavailable = 'Indisponible';

Money? _charges(Lease lease) => lease.terms
    .where((term) => term.component.semanticKey == 'charges')
    .map((term) => term.amount)
    .cast<Money?>()
    .firstOrNull;

/// Plafond légal du dépôt en mois de loyer hors charges : 1 pour un bail vide,
/// 2 pour un meublé ; aucun pour les autres régimes.
int? _depositCapMonths(String regimeKey) => switch (regimeKey) {
  'fr.residential.unfurnished' => 1,
  'fr.residential.furnished' => 2,
  _ => null,
};

/// Onglet Finances : garantie et caution, conditions en vigueur, solde.
List<Widget> leaseFinanceTab(LeaseDetailContext c) {
  final lease = c.lease;
  final extras = c.extras;
  final tenancy = c.tenancy;
  final balance = extras?.balance;
  final deposit = lease.deposit?.amount ?? tenancy?.rent?.deposit;
  final rent = lease.rent;
  final charges = _charges(lease);
  final held = tenancy?.depositHeld;
  final cap = _depositCapMonths(lease.summary.regimeKey);
  final rentTerm = lease.terms.where((t) => t.component.isRent).firstOrNull;
  final irl = lease.jurisdictionData['revision_index'] == 'irl';

  String? depositBadge;
  KitTone depositTone = KitTone.info;
  if (deposit != null && rent != null && cap != null) {
    final within = deposit.minor <= rent.minor * cap;
    depositBadge = within ? 'Plafond $cap mois' : 'Plafond dépassé';
    depositTone = within ? KitTone.info : KitTone.danger;
  }

  final heldKnown = tenancy != null;
  final remaining = deposit != null && heldKnown
      ? Money(
          (deposit.minor - (held?.minor ?? 0)).clamp(0, deposit.minor),
          deposit.currency,
        )
      : null;

  return [
    const LeaseSectionTitle('Garantie & caution'),
    KitRegister(
      children: [
        if (deposit != null)
          LeaseKeyRow(
            label: 'Dépôt de garantie',
            value: deposit.text,
            valueColor: KitColors.okDark,
            badge: depositBadge,
            badgeTone: depositTone,
          ),
        if (deposit != null)
          if (heldKnown)
            LeaseKeyRow(
              label: 'Caution encaissée',
              value: (held ?? Money(0, deposit.currency)).text,
              badge: held != null && held.minor >= deposit.minor
                  ? 'Payée'
                  : null,
            )
          else
            const LeaseKeyRow(
              label: 'Caution encaissée',
              value: _unavailable,
              valueColor: KitColors.muted,
            ),
        if (remaining != null)
          LeaseKeyRow(label: 'Reste dû caution', value: remaining.text),
        if (balance != null)
          LeaseKeyRow(label: 'Avance encaissée', value: balance.advance.text)
        else if (extras?.balanceUnavailable ?? false)
          const LeaseKeyRow(
            label: 'Avance encaissée',
            value: _unavailable,
            valueColor: KitColors.muted,
          ),
      ],
    ),
    const LeaseSectionTitle('Conditions en vigueur'),
    KitRegister(
      children: [
        if (rent != null)
          LeaseKeyRow(
            label: 'Loyer',
            value: rent.text,
            badge: rentTerm?.indexed ?? false
                ? (irl ? 'Indexé IRL' : 'Indexé')
                : null,
            badgeTone: KitTone.info,
          ),
        if (charges != null)
          LeaseKeyRow(label: 'Provision sur charges', value: charges.text),
        if (tenancy?.rent case final summary?)
          LeaseKeyRow(
            label: 'Total mensuel',
            value: summary.total.text,
            valueColor: KitColors.okDark,
          )
        else if (extras?.tenancyUnavailable ?? false)
          const LeaseKeyRow(
            label: 'Total mensuel',
            value: _unavailable,
            valueColor: KitColors.muted,
          ),
        if (balance != null)
          _balanceRow(balance.balance)
        else if (extras?.balanceUnavailable ?? false)
          const LeaseKeyRow(
            label: 'Solde du locataire',
            value: _unavailable,
            valueColor: KitColors.muted,
          ),
      ],
    ),
    const KitNote(
      icon: LeaseIcons.note,
      text: 'La restitution du dépôt (délai légal de 1 mois, 2 mois si écarts) et la régularisation des charges s’ouvrent à la sortie du locataire.',
    ),
  ];
}

Widget _balanceRow(Money balance) {
  if (balance.minor > 0) {
    return LeaseKeyRow(
      label: 'Solde du locataire',
      value: balance.text,
      valueColor: KitColors.error,
      badge: 'Solde dû',
      badgeTone: KitTone.danger,
    );
  }
  if (balance.minor < 0) {
    return LeaseKeyRow(
      label: 'Solde du locataire',
      value: Money(-balance.minor, balance.currency).text,
      badge: 'Avance',
    );
  }
  return LeaseKeyRow(label: 'Solde du locataire', value: balance.text);
}
