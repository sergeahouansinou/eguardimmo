import 'package:eguardimmo/features/agency/money/banking/models/bank_account.dart';
import 'package:eguardimmo/features/agency/money/banking/models/bank_enums.dart';
import 'package:eguardimmo/features/agency/money/banking/models/bank_line.dart';
import 'package:eguardimmo/features/agency/money/banking/models/bank_match.dart';
import 'package:eguardimmo/features/agency/money/banking/models/bank_reconciliation.dart';
import 'package:eguardimmo/features/agency/money/banking/models/bank_rule.dart';
import 'package:eguardimmo/features/agency/money/banking/models/bank_statement.dart';
import 'package:eguardimmo/features/agency/money/banking/models/banking_overview.dart';
import 'package:eguardimmo/features/agency/money/banking/models/csv_profile.dart';
import 'package:eguardimmo/features/agency/money/banking/models/line_filter.dart';
import 'package:eguardimmo/features/agency/money/banking/online/models/online_payment.dart';
import 'package:eguardimmo/features/agency/money/banking/online/models/payment_account.dart';
import 'package:flutter_test/flutter_test.dart';

import 'banking_fixtures.dart';

void main() {
  group('comptes', () {
    test('compte : identifiant masqué, jamais l’IBAN complet', () {
      final account = BankAccount.fromJson(accountJson());
      expect(account.maskedIdentifier, '•••• 0189');
      expect(account.ledgerRole, LedgerRole.bank);
      expect(account.openingBalance.minor, 125000);
      expect(account.closed, isFalse);
      expect(account.reconciliationFrom, DateTime(2026));
      expect(account.csvProfile?.delimiter, ';');
    });

    test('compte clôturé et compte de tiers', () {
      final account = BankAccount.fromJson(
        accountJson(role: 'trust_bank', status: 'closed', withProfile: false),
      );
      expect(account.closed, isTrue);
      expect(account.ledgerRole, LedgerRole.trustBank);
      expect(account.csvProfile, isNull);
    });

    test('rôle inconnu : échec explicite, jamais une valeur par défaut', () {
      expect(
        () => BankAccount.fromJson(accountJson(role: 'inconnu')),
        throwsFormatException,
      );
    });

    test('profil CSV : les numéros de colonne restent des entiers', () {
      final profile = CsvProfile.fromJson({
        ...csvProfileJson(),
        'columns': {'booking_date': 1, 'label': 2, 'amount': 3},
      });
      expect(profile.toJson()['columns'], {
        'booking_date': 1,
        'label': 2,
        'amount': 3,
      });
    });
  });

  group('synthèse', () {
    test('soldes, écart et compteurs tels que le serveur les calcule', () {
      final overview = BankingOverview.fromJson(overviewJson());
      expect(overview.bankBalance?.minor, 482050);
      expect(overview.bookBalance?.minor, 480000);
      expect(overview.gap?.minor, 2050);
      expect(overview.counts.unmatched, 4);
      expect(overview.lastStatement?.periodTo, DateTime(2026, 12, 18));
    });

    test('sans compte : soldes absents, pas de zéro inventé', () {
      final overview = BankingOverview.fromJson(
        overviewJson(withAccount: false),
      );
      expect(overview.account, isNull);
      expect(overview.bankBalance, isNull);
      expect(overview.gap, isNull);
    });
  });

  group('relevés', () {
    test('relevé annulé', () {
      final statement = BankStatement.fromJson(
        statementJson(
          voidedAt: '2026-12-20T08:00:00+00:00',
          voidReason: 'Mauvais compte',
        ),
      );
      expect(statement.isVoid, isTrue);
      expect(statement.voidReason, 'Mauvais compte');
      expect(statement.linesDuplicated, 2);
    });

    test('aperçu : lignes refusées avec leur code', () {
      final preview = StatementPreview.fromJson(previewJson());
      expect(preview.wouldImport, 10);
      expect(preview.rejected.single.line, 7);
      expect(preview.rejected.single.code, 'invalid_amount');
      expect(preview.lines.single.amount.minor, 35000);
    });
  });

  group('lignes et pointage', () {
    test('ligne avec suggestion : explications en français', () {
      final line = BankLine.fromJson(lineJson());
      expect(line.isCredit, isTrue);
      expect(line.state, LineState.unmatched);
      expect(line.lockVersion, 3);
      final suggestion = line.suggestion!;
      expect(suggestion.confidence, Confidence.exact);
      expect(suggestion.preselected, isTrue);
      expect(suggestion.targets.single.amount, 35000);
      expect(suggestion.explanations, [
        'Montant égal au reste dû',
        'Nom du locataire dans le libellé',
      ]);
    });

    test('ligne ignorée : motif lu', () {
      final line = BankLine.fromJson(
        lineJson(state: 'ignored', withSuggestion: false),
      );
      expect(line.ignoreReason, IgnoreReason.internalTransfer);
      expect(line.suggestion, isNull);
    });

    test('écriture candidate et pointage annulé', () {
      final book = BookLine.fromJson(bookLineJson());
      expect(book.side, Direction.debit);
      expect(book.entryReference, 'ECR-2026-0412');
      final match = BankMatch.fromJson(
        matchJson(undoneAt: '2026-12-20T08:00:00+00:00'),
      );
      expect(match.isUndone, isTrue);
      expect(match.items, hasLength(2));
    });

    test('filtre : tout part au serveur, la période devient une date', () {
      const filter = LineFilter(
        tab: LineTab.suggestions,
        direction: Direction.credit,
        period: LinePeriod.quarter,
        accountId: accountId,
      );
      expect(filter.query(DateTime(2026, 12, 21)), {
        'state': 'unmatched',
        'suggested': 1,
        'direction': 'credit',
        'from': '2026-10-01',
        'account_id': accountId,
      });
      expect(filter.activeCount, 3);
    });
  });

  group('rapprochements et règles', () {
    test('état brouillon validable', () {
      final item = BankReconciliation.fromJson(reconciliationJson());
      expect(item.isDraft, isTrue);
      expect(item.validatable, isTrue);
      expect(item.hasBalanceProof, isTrue);
      expect(item.unmatchedLines.single.amount, 2050);
      expect(item.unexplainedDifference.minor, 0);
    });

    test('état avec trou de relevé : non validable', () {
      final item = BankReconciliation.fromJson(
        reconciliationJson(hasGap: true, validatable: false, unexplained: 100),
      );
      expect(item.hasGap, isTrue);
      expect(item.gaps.single.expectedOpening, 100000);
      expect(item.validatable, isFalse);
    });

    test('règle : confiance forte et verrou', () {
      final rule = BankRule.fromJson(ruleJson());
      expect(rule.strong, isTrue);
      expect(rule.lockVersion, 2);
      expect(rule.direction, Direction.debit);
      expect(rule.action, RuleAction.suggestBankCharges);
    });

    test('brouillon de règle : conditions vides envoyées à null', () {
      const draft = BankRuleDraft(
        name: ' Frais ',
        action: RuleAction.suggestIgnore,
        strong: false,
        active: true,
        ignoreReason: IgnoreReason.outOfScope,
        targetLeaseId: 'bail-a-ignorer',
      );
      final json = draft.toJson();
      expect(json['name'], 'Frais');
      expect(json['label_contains'], isNull);
      expect(json['target_lease_id'], isNull);
      expect(json['ignore_reason'], 'out_of_scope');
      expect(json['confidence'], 'weak');
    });
  });

  group('paiements en ligne', () {
    test('page : onglets, chiffres du mois et ligne', () {
      final page = OnlinePaymentsPage.fromJson(onlinePageJson());
      expect(page.tabs['all'], 1);
      expect(page.kpis.paidAmount.minor, 35000);
      expect(page.kpis.feesAmount.minor, 520);
      final payment = page.items.single;
      expect(payment.state, OnlineState.paid);
      expect(payment.net?.minor, 34480);
      expect(payment.fees?.total.minor, 520);
      expect(payment.methodLabel, 'Carte bancaire');
      expect(payment.place, 'Résidence Le Roux · LOT-49335');
    });

    test('règlement échoué : code d’échec et pas de net inventé', () {
      final payment = OnlinePayment.fromJson({
        ...onlinePaymentJson(
          state: 'failed',
          status: 'failed',
          failureCode: 'card_declined',
        ),
        'net': null,
        'fees': null,
      });
      expect(payment.failureCode, 'card_declined');
      expect(payment.net, isNull);
      expect(payment.fees, isNull);
    });

    test('compte de paiement : absent, en cours, prêt', () {
      expect(PaymentAccountState.fromBody({'data': null}).account, isNull);
      final pending = PaymentAccountState.fromBody(
        paymentAccountJson(url: 'https://connect.stripe.com/setup/x'),
      ).account!;
      expect(pending.status, PaymentAccountStatus.pending);
      expect(pending.onboardingUrl, 'https://connect.stripe.com/setup/x');
      final ready = PaymentAccountState.fromBody(
        paymentAccountJson(status: 'ready'),
      ).account!;
      expect(ready.ready, isTrue);
    });
  });
}
