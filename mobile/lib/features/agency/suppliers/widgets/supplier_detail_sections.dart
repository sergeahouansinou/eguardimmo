import 'package:flutter/material.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/utils/formatters.dart';
import '../../contracts/models/contract_formats.dart';
import '../../contracts/models/supplier_contract.dart';
import '../../contracts/widgets/contract_badges.dart';
import '../../maintenance/widgets/journal_badges.dart';
import '../../models/agency_intervention.dart';
import '../../shared/planche/planche.dart';
import '../models/supplier_detail.dart';
import '../models/supplier_invoice.dart';
import '../models/supplier_party.dart';
import '../models/supplier_profile.dart';
import 'supplier_row.dart';
import 'supplier_trade_icon.dart';

/// Nombre d'interventions montrées sur la fiche ; « Tout voir » ouvre la
/// maintenance.
const supplierInterventionsShown = 3;

/// Message d'une section de la fiche qui n'a pas pu être lue.
class const SupplierSectionError(final String message, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlancheNote(
    text: message,
    icon: PlancheIcons.warning,
    color: PlancheColors.error,
  );
}

class const SupplierSummary(final SupplierDetail detail, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final profile = detail.profile;
    final names = detail.tradeNames;
    return PlancheCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          SupplierTile(trade: names.firstOrNull, size: 44),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 4,
              children: [
                Text(
                  profile.name,
                  style: PlancheText.heading.copyWith(
                    fontSize: 16,
                    height: 22 / 16,
                  ),
                ),
                if (profile.contact != null)
                  Text(profile.contact!.headline, style: PlancheText.t2),
                PlancheBadgeRow(
                  badges: [
                    supplierStatusBadge(profile.status),
                    if (profile.preferred)
                      const PlancheBadge(
                        label: 'Préféré',
                        tone: PlancheTone.warning,
                        icon: PlancheIcons.starFill,
                      ),
                    for (var i = 0; i < names.length; i++)
                      PlancheBadge(
                        label: names[i],
                        tone: i == 0 ? PlancheTone.info : PlancheTone.neutral,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class const SupplierContactSection(
  final SupplierSection<SupplierContact> contact, {
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final data = contact.data;
    if (data == null) return SupplierSectionError(contact.error!);
    final rows = [
      if (data.email != null) ('E-mail', data.email!),
      if (data.phone != null) ('Téléphone', data.phone!),
      if (data.address != null) ('Adresse', data.address!.oneLine),
      if (data.siret != null) ('SIRET', data.siret!),
    ];
    if (rows.isEmpty) {
      return const PlancheNote(text: 'Aucune coordonnée renseignée.');
    }
    return PlancheCard(child: PlancheKvrList(rows: rows));
  }
}

class const SupplierConditions(final SupplierProfile profile, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final days = profile.paymentTermsDays;
    return PlancheCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PlancheKvrList(
            rows: [
              (
                'Délai de paiement',
                days == null
                    ? 'Non précisé'
                    : days == 0
                    ? 'Comptant'
                    : '$days jours',
              ),
              ('Fournisseur préféré', profile.preferred ? 'Oui' : 'Non'),
              (
                'Référencé le',
                Formatters.dateLong(profile.createdAt.toLocal()),
              ),
            ],
          ),
          if (profile.internalNote != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                profile.internalNote!,
                style: PlancheText.t2.copyWith(fontSize: 13, height: 18 / 13),
              ),
            ),
        ],
      ),
    );
  }
}

class const SupplierInterventionsSection(
  final SupplierSection<List<AgencyIntervention>> interventions, {
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final list = interventions.data;
    if (list == null) return SupplierSectionError(interventions.error!);
    if (list.isEmpty) {
      return const PlancheNote(text: 'Aucune intervention confiée.');
    }
    return PlancheRegister(
      children: [
        for (final intervention in list.take(supplierInterventionsShown))
          PlancheListItem(
            title: intervention.title,
            subtitle:
                '${intervention.unitLabel} · ${Formatters.dateLong(intervention.reportedOn)}',
            icon: PlancheIcons.wrench,
            tone: intervention.status == InterventionStatus.inProgress
                ? PlancheTone.warning
                : PlancheTone.info,
            trailing: journalStatusBadge(intervention.status),
            onTap: () => Navigator.pushNamed<Object?>(
              context,
              RouteName.agencyIntervention,
              arguments: ResourceArgs(intervention.id),
            ),
          ),
      ],
    );
  }
}

class const SupplierInvoicesSection(
  final SupplierSection<SupplierInvoices> invoices, {
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final data = invoices.data;
    if (data == null) return SupplierSectionError(invoices.error!);
    if (data.invoices.isEmpty) {
      return PlancheNote(
        text: data.unreadable > 0
            ? '${data.unreadable} fiche(s) d’intervention n’ont pas pu être lues : aucune facture affichée.'
            : 'Aucune facture.',
      );
    }
    return PlancheRegister(
      children: [
        for (final invoice in data.invoices.take(supplierInterventionsShown))
          PlancheListItem(
            title: invoice.number,
            subtitle: invoice.dueOn == null
                ? invoice.total.text
                : 'Échéance ${Formatters.dateLong(invoice.dueOn!)} · ${invoice.total.text}',
            icon: PlancheIcons.document,
            trailing: PlancheBadge(
              label: invoice.status.label,
              tone: switch (invoice.status) {
                SupplierInvoiceStatus.allocated => PlancheTone.ok,
                SupplierInvoiceStatus.recorded => PlancheTone.warning,
                SupplierInvoiceStatus.cancelled => PlancheTone.neutral,
              },
            ),
          ),
      ],
    );
  }
}

class const SupplierContractsSection(
  final SupplierSection<List<SupplierContract>> contracts, {
  super.key,
  required final bool canWrite,
  required final VoidCallback onNew,
  required final ValueChanged<SupplierContract> onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final list = contracts.data;
    if (list == null) return SupplierSectionError(contracts.error!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        if (list.isEmpty)
          const PlancheNote(text: 'Aucun contrat.')
        else
          for (final contract in list)
            Semantics(
              button: true,
              label: contract.title,
              child: InkWell(
                onTap: () => onOpen(contract),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 4,
                    children: [
                      Row(
                        spacing: 8,
                        children: [
                          Expanded(
                            child: Text(
                              contract.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: PlancheText.t1,
                            ),
                          ),
                          contractStatusBadge(contract.status),
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(contract.amount.text, style: PlancheText.amount),
                          contractFrequencyBadge(contract.frequency),
                          if (contract.endsOn != null)
                            Text(
                              'jusqu’au ${contractDay(contract.endsOn!)}',
                              style: PlancheText.t3,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        if (canWrite)
          Center(
            child: PlancheTextButton(
              label: 'Nouveau contrat',
              icon: PlancheIcons.document,
              onPressed: onNew,
            ),
          ),
      ],
    );
  }
}
