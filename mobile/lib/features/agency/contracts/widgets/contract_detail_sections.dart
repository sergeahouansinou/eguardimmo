import 'package:flutter/material.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/utils/formatters.dart';
import '../../shared/planche/planche.dart';
import '../models/contract_formats.dart';
import '../models/supplier_contract.dart';
import 'contract_badges.dart';

/// En-tête de la fiche : titre, référence, statuts et lien vers le
/// fournisseur.
class const ContractSummary(final SupplierContract contract, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlancheCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(
          contract.title,
          style: PlancheText.heading.copyWith(fontSize: 16, height: 22 / 16),
        ),
        Text('Référence ${contract.reference}', style: PlancheText.t2),
        PlancheBadgeRow(
          badges: [
            contractStatusBadge(contract.status),
            PlancheBadge(
              label: contract.frequency.label,
              tone: PlancheTone.info,
            ),
            if (contract.autoRenew)
              const PlancheBadge(
                label: 'Renouvellement auto',
                tone: PlancheTone.info,
                icon: PlancheIcons.sync,
              ),
            if (contract.expiresSoon)
              const PlancheBadge(
                label: 'Expire bientôt',
                tone: PlancheTone.danger,
                icon: PlancheIcons.clockFill,
              ),
          ],
        ),
        _SupplierLink(contract.supplier),
      ],
    ),
  );
}

class const _SupplierLink(final ContractSupplier supplier)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Ouvrir le fournisseur ${supplier.label}',
    child: InkWell(
      onTap: () => Navigator.pushNamed<Object?>(
        context,
        RouteName.agencySupplier,
        arguments: ResourceArgs(supplier.id),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Row(
          spacing: 8,
          children: [
            const Icon(
              PlancheIcons.building,
              size: 16,
              color: PlancheColors.accentDark,
            ),
            Expanded(
              child: Text(
                supplier.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: PlancheText.t1.copyWith(
                  color: PlancheColors.accentDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Icon(
              PlancheIcons.chevron,
              size: 15,
              color: PlancheColors.chevron,
            ),
          ],
        ),
      ),
    ),
  );
}

/// Montant : gros chiffre et périodicité.
class const ContractAmount(final SupplierContract contract, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlancheCard(
    boxed: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(
          contract.amount.text,
          style: PlancheText.amount.copyWith(fontSize: 24, height: 30 / 24),
        ),
        Text(contract.frequency.per, style: PlancheText.t2),
      ],
    ),
  );
}

class const ContractPeriod(final SupplierContract contract, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlancheCard(
    child: PlancheKvrList(
      rows: [
        ('Début', contractDay(contract.startsOn)),
        (
          'Fin',
          contract.endsOn == null
              ? 'Indéterminée'
              : contractDay(contract.endsOn!),
        ),
        if (contract.autoRenew)
          (
            'Préavis de renouvellement',
            contract.renewalNoticeDays == null
                ? 'Non précisé'
                : '${contract.renewalNoticeDays} jours',
          ),
        ('Créé le', Formatters.dateTime(contract.createdAt.toLocal())),
      ],
    ),
  );
}

class const ContractDetails(final SupplierContract contract, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final document = contract.document;
    return PlancheCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PlancheKvrList(
            rows: [
              ('Contact', contract.contactName ?? '—'),
              ('Bien', contract.propertyLabel),
              ('Créé par', contract.createdByName ?? '—'),
            ],
          ),
          if (document != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Semantics(
                container: true,
                label:
                    '${document.name}, fichier joint, ${Formatters.fileSize(document.sizeBytes)}',
                child: ExcludeSemantics(
                  child: Row(
                    spacing: 10,
                    children: [
                      const Icon(
                        PlancheIcons.paperclip,
                        size: 20,
                        color: PlancheColors.accentDark,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              document.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: PlancheText.t1.copyWith(fontSize: 13),
                            ),
                            Text(
                              'Fichier joint · ${Formatters.fileSize(document.sizeBytes)}',
                              style: PlancheText.t3,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
