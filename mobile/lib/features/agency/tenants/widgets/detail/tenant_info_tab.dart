import 'package:flutter/material.dart';

import '../../../../../core/utils/formatters.dart';
import '../../../documents/models/library_document.dart';
import '../../../kit/kit_buttons.dart';
import '../../../kit/kit_style.dart';
import '../../models/tenant_detail.dart';
import '../../models/tenant_lease_facts.dart';
import '../../models/tenant_party.dart';
import '../../models/tenant_receipts.dart';
import '../../services/tenant_documents_service.dart';
import '../tenant_icons.dart';
import 'tenant_header.dart';
import 'tenant_info_card.dart';

class const TenantInfoTab({
  super.key,
  required final TenantDetail detail,
  required final List<TenantReceipt> receipts,
  required final VoidCallback onSeeDocuments,
}) extends StatelessWidget {
  String _or(String? value) => value == null || value.isEmpty ? '—' : value;

  @override
  Widget build(BuildContext context) {
    final profile = detail.profile;
    final current = detail.currentLease;
    final facts = current == null ? null : TenantLeaseFacts(current);
    final latest = receipts.firstOrNull;
    final payments = [
      for (final payment in detail.payments)
        if (!payment.cancelled) payment,
    ].take(3);
    final documents = detail.documents;
    final identity = documents?.where(TenantDocumentsService.isIdentity);
    final others = [
      for (final document in documents ?? const <LibraryDocument>[])
        if (!TenantDocumentsService.isIdentity(document)) document,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        TenantInfoCard(
          icon: KitIcons.person,
          title: 'Informations personnelles',
          rows: [
            if (profile.kind == PartyKind.company)
              ('Raison sociale', _or(profile.companyName))
            else ...[
              ('Prénom', _or(profile.firstName)),
              ('Nom', _or(profile.lastName)),
            ],
            ('Téléphone', _or(profile.primary(ContactType.phone)?.value)),
            ('E-mail', _or(profile.primary(ContactType.email)?.value)),
            ('Adresse', _or(profile.address?.oneLine)),
            if (profile.kind == PartyKind.person)
              ('Profession', _or(profile.profession)),
          ],
        ),
        if (facts != null)
          TenantInfoCard(
            icon: TenantIcons.lease,
            title: current!.line.isLive ? 'Bail en cours' : 'Dernier bail',
            rows: [
              ('Résidence / Unité', [facts.title].join()),
              if (facts.regime != null) ('Type de bail', facts.regime!),
              ('Date de début', tenantDate(facts.start)),
              ('Date de fin', tenantDate(facts.end)),
              if (facts.rent != null) ('Loyer mensuel', facts.rent!.text),
              if (facts.charges != null)
                ('Charges mensuelles', facts.charges!.text),
              ('Statut', tenantStateLabel(detail.state)),
            ],
          ),
        TenantInfoCard(
          icon: TenantIcons.receipt,
          title: 'Quittance la plus récente',
          empty: 'Aucune quittance émise',
          rows: latest == null
              ? const []
              : [
                  ('Référence', latest.number),
                  (
                    'Mois',
                    Formatters.monthYear(latest.installment.periodStart),
                  ),
                  ('Montant', latest.amount.text),
                  ('État', latest.state.label),
                ],
        ),
        TenantInfoCard(
          icon: TenantIcons.collect,
          title: 'Derniers paiements',
          empty: 'Aucun paiement enregistré',
          rows: [
            for (final payment in payments)
              (
                '${Formatters.dateLong(payment.receivedOn)} · ${payment.method.label}',
                payment.amount.text,
              ),
          ],
        ),
        TenantInfoCard(
          icon: TenantIcons.documents,
          title: 'Documents',
          action: KitTextButton(
            label: 'Voir tout',
            small: true,
            onPressed: onSeeDocuments,
          ),
          rows: documents == null
              ? const [('Documents', 'Indisponible')]
              : [
                  (
                    'Pièce d’identité',
                    identity != null && identity.isNotEmpty
                        ? 'Fichier disponible'
                        : 'Aucun fichier',
                  ),
                  (
                    others.length == 1
                        ? '1 document'
                        : '${others.length} documents',
                    others.isEmpty
                        ? '—'
                        : 'Dernier ajout : ${Formatters.dateLong(_latest(others))}',
                  ),
                ],
        ),
      ],
    );
  }

  DateTime _latest(List<LibraryDocument> documents) => documents
      .map((document) => document.createdAt)
      .reduce((a, b) => a.isAfter(b) ? a : b);
}
