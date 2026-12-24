import 'package:flutter/widgets.dart';

import 'role_matrix.dart';

class const RoleGroup({
  required final String label,
  required final IconData icon,
  required final List<RoleDomain> domains,
});

const _fallbackLabel = 'Autres droits';

const _layout = <(String, IconData, List<String>)>[
  (
    'Mandats et parties',
    IconData(0xf741, fontFamily: 'AuthIcons'),
    [
      'mandates',
      'mandate_documents',
      'mandate_defaults',
      'parties',
      'parties_followup',
      'parties_sensitive',
      'parties_anonymize',
      'reference_data',
    ],
  ),
  (
    'Biens et baux',
    IconData(0xf6ca, fontFamily: 'AuthIcons'),
    [
      'properties',
      'planning',
      'planning_task_progress',
      'leases',
      'leases_followup',
      'inspections',
    ],
  ),
  (
    'Loyers et recouvrement',
    IconData(0xf639, fontFamily: 'AuthIcons'),
    ['rent_collection', 'rent_operations', 'rent_refunds', 'recovery'],
  ),
  (
    'Facturation',
    IconData(0xf3e7, fontFamily: 'AuthIcons'),
    ['invoices', 'credit_notes'],
  ),
  (
    'Charges et reversements',
    IconData(0xf8ea, fontFamily: 'AuthIcons'),
    [
      'charges',
      'charges_third_party',
      'charges_issue',
      'owner_funds',
      'owner_funds_sensitive',
    ],
  ),
  (
    'Banque et comptabilité',
    IconData(0xf5c5, fontFamily: 'AuthIcons'),
    [
      'banking',
      'banking_accounts',
      'accounting_ledger',
      'accounting_matching',
      'accounting_periods',
      'investments',
      'investments_read',
      'tax_read',
      'tax_prepare',
      'tax_publish',
      'tax_export',
    ],
  ),
  (
    'Interventions',
    IconData(0xf8a1, fontFamily: 'AuthIcons'),
    [
      'maintenance',
      'maintenance_invoices',
      'maintenance_allocations',
      'maintenance_payments',
    ],
  ),
  (
    'Comptes rendus',
    IconData(0xf8d1, fontFamily: 'AuthIcons'),
    [
      'reporting',
      'reporting_registers',
      'reporting_publish',
      'reporting_export',
      'reporting_assumptions',
      'reporting_finance_export',
    ],
  ),
  (
    'Messagerie et documents',
    IconData(0xf8bc, fontFamily: 'AuthIcons'),
    [
      'messaging_external',
      'messaging_moderation',
      'campaigns',
      'campaigns_send',
      'documents',
    ],
  ),
  (
    'Annonces et paiements',
    IconData(0xf616, fontFamily: 'AuthIcons'),
    ['listings', 'bookings', 'online_payments', 'psp_account'],
  ),
  (
    'Équipe et agence',
    IconData(0xf43d, fontFamily: 'AuthIcons'),
    [
      'team',
      'member_profile',
      'saved_views',
      'activity_log',
      'activity_detail',
      'activity_export',
      'subscription',
      'subscription_invoices',
      'subscription_billing',
      'support_access',
      'privacy_requests',
    ],
  ),
];

/// Regroupe les domaines de la matrice par thème ; un domaine inconnu du
/// regroupement reste visible, en fin de liste.
List<RoleGroup> groupDomains(List<RoleDomain> domains) {
  final byKey = {for (final domain in domains) domain.key: domain};
  final placed = <String>{};
  final groups = <RoleGroup>[];
  for (final (label, icon, keys) in _layout) {
    final members = [for (final key in keys) ?byKey[key]];
    placed.addAll(keys);
    if (members.isNotEmpty) {
      groups.add(RoleGroup(label: label, icon: icon, domains: members));
    }
  }
  final rest = [
    for (final domain in domains)
      if (!placed.contains(domain.key)) domain,
  ];
  if (rest.isNotEmpty) {
    groups.add(
      RoleGroup(
        label: _fallbackLabel,
        icon: IconData(0xf43d, fontFamily: 'AuthIcons'),
        domains: rest,
      ),
    );
  }
  return groups;
}
