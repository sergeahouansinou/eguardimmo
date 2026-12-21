import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/register_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../models/money_access.dart';
import '../money_route_names.dart';
import '../viewmodels/money_access_viewmodel.dart';

typedef _Entry = ({
  String title,
  String subtitle,
  IconData icon,
  String route,
  String domain,
});

typedef _Section = ({String title, List<_Entry> entries});

const _sections = <_Section>[
  (
    title: 'Encaissements',
    entries: [
      (
        title: 'Loyers du mois',
        subtitle: 'Appelé, encaissé et reste dû par période',
        icon: Icons.calendar_month_outlined,
        route: MoneyRoutes.rentOverview,
        domain: MoneyDomain.rentCollection,
      ),
      (
        title: 'Appels de loyer',
        subtitle: 'Échéances, avis et émission',
        icon: Icons.event_note_outlined,
        route: MoneyRoutes.installments,
        domain: MoneyDomain.rentCollection,
      ),
      (
        title: 'Paiements',
        subtitle: 'Enregistrer et consulter les encaissements',
        icon: Icons.payments_outlined,
        route: MoneyRoutes.payments,
        domain: MoneyDomain.rentCollection,
      ),
      (
        title: 'Quittances',
        subtitle: 'Émission, aperçu et envoi',
        icon: Icons.receipt_long_outlined,
        route: MoneyRoutes.receipts,
        domain: MoneyDomain.rentCollection,
      ),
    ],
  ),
  (
    title: 'Facturation',
    entries: [
      (
        title: 'Factures',
        subtitle: 'Création, envoi et règlements',
        icon: Icons.description_outlined,
        route: MoneyRoutes.invoices,
        domain: MoneyDomain.invoices,
      ),
      (
        title: 'Avoirs',
        subtitle: 'Notes de crédit émises',
        icon: Icons.assignment_return_outlined,
        route: MoneyRoutes.creditNotes,
        domain: MoneyDomain.creditNotes,
      ),
    ],
  ),
  (
    title: 'Charges',
    entries: [
      (
        title: 'Dépenses',
        subtitle: 'Saisie, justificatifs et validation',
        icon: Icons.shopping_bag_outlined,
        route: MoneyRoutes.expenses,
        domain: MoneyDomain.charges,
      ),
      (
        title: 'Régularisation des charges',
        subtitle: 'Exercices, décomptes et émission',
        icon: Icons.balance_outlined,
        route: MoneyRoutes.exercises,
        domain: MoneyDomain.charges,
      ),
    ],
  ),
  (
    title: 'Banque',
    entries: [
      (
        title: 'Comptes bancaires',
        subtitle: 'Agence et tiers, relevés importés',
        icon: Icons.account_balance_outlined,
        route: MoneyRoutes.bankAccounts,
        domain: MoneyDomain.banking,
      ),
      (
        title: 'Transactions',
        subtitle: 'Lignes à rapprocher des écritures',
        icon: Icons.swap_horiz_rounded,
        route: MoneyRoutes.bankLines,
        domain: MoneyDomain.banking,
      ),
      (
        title: 'Rapprochements',
        subtitle: 'États de rapprochement validés',
        icon: Icons.fact_check_outlined,
        route: MoneyRoutes.reconciliations,
        domain: MoneyDomain.banking,
      ),
      (
        title: 'Paiements en ligne',
        subtitle: 'Règlements reçus par carte ou virement',
        icon: Icons.credit_card_outlined,
        route: MoneyRoutes.onlinePayments,
        domain: MoneyDomain.onlinePayments,
      ),
      (
        title: 'Compte de paiement',
        subtitle: 'Ouverture et vérification du compte',
        icon: Icons.verified_user_outlined,
        route: MoneyRoutes.paymentAccount,
        domain: MoneyDomain.pspAccount,
      ),
    ],
  ),
  (
    title: 'Reversements',
    entries: [
      (
        title: 'Reversements aux propriétaires',
        subtitle: 'Lots, exécution et relevés',
        icon: Icons.outbox_outlined,
        route: MoneyRoutes.payouts,
        domain: MoneyDomain.ownerFunds,
      ),
      (
        title: 'Retenues',
        subtitle: 'Sommes bloquées avant reversement',
        icon: Icons.lock_clock_outlined,
        route: MoneyRoutes.holds,
        domain: MoneyDomain.ownerFunds,
      ),
      (
        title: 'Honoraires de gestion',
        subtitle: 'Relevés et simulation',
        icon: Icons.percent_rounded,
        route: MoneyRoutes.fees,
        domain: MoneyDomain.ownerFunds,
      ),
      (
        title: 'Fonds de tiers',
        subtitle: 'Dépôts, retraits et couverture',
        icon: Icons.savings_outlined,
        route: MoneyRoutes.trust,
        domain: MoneyDomain.ownerFunds,
      ),
      (
        title: 'Comptes de reversement',
        subtitle: 'Demandes de changement d’IBAN',
        icon: Icons.assignment_ind_outlined,
        route: MoneyRoutes.payoutRequests,
        domain: MoneyDomain.ownerFunds,
      ),
    ],
  ),
  (
    title: 'Comptabilité',
    entries: [
      (
        title: 'Grand livre',
        subtitle: 'Mouvements par compte, exports',
        icon: Icons.menu_book_outlined,
        route: MoneyRoutes.ledger,
        domain: MoneyDomain.accountingLedger,
      ),
      (
        title: 'Écritures',
        subtitle: 'Journal des écritures comptables',
        icon: Icons.list_alt_outlined,
        route: MoneyRoutes.entries,
        domain: MoneyDomain.accountingLedger,
      ),
      (
        title: 'Balance',
        subtitle: 'Totaux débit et crédit par compte',
        icon: Icons.align_horizontal_center_outlined,
        route: MoneyRoutes.trialBalance,
        domain: MoneyDomain.accountingLedger,
      ),
      (
        title: 'Périodes',
        subtitle: 'Mois ouverts et clôturés',
        icon: Icons.date_range_outlined,
        route: MoneyRoutes.periods,
        domain: MoneyDomain.accountingPeriods,
      ),
    ],
  ),
];

/// Les entrées sont masquées d'après les droits du rôle ; sans lecture des
/// droits, tout est proposé et le serveur tranche à l'ouverture de l'écran.
class const MoneyHubScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final access = context.watch<MoneyAccessViewModel>().state.dataOrNull;
    bool visible(_Entry entry) => access?.canRead(entry.domain) ?? true;
    return SubPageScaffold(
      title: 'Argent',
      fallbackRoute: RouteName.agencyHome,
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        children: [
          for (final section in _sections)
            if (section.entries.any(visible)) ...[
              SectionLabel(title: section.title),
              RuledGroup(
                children: [
                  for (final entry in section.entries.where(visible))
                    RegisterRow(
                      title: entry.title,
                      subtitle: entry.subtitle,
                      icon: entry.icon,
                      onTap: () =>
                          Navigator.pushNamed<Object?>(context, entry.route),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.section),
            ],
        ],
      ),
    );
  }
}
