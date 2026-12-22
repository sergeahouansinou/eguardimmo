import 'package:eguardimmo/core/utils/json_reader.dart';
import 'package:eguardimmo/features/agency/money/accounting/models/account_ledger.dart';
import 'package:eguardimmo/features/agency/money/accounting/models/accounting_period.dart';
import 'package:eguardimmo/features/agency/money/accounting/models/journal_entry.dart';
import 'package:eguardimmo/features/agency/money/accounting/models/journal_line.dart';
import 'package:eguardimmo/features/agency/money/accounting/models/lease_movements.dart';
import 'package:eguardimmo/features/agency/money/accounting/models/ledger_account.dart';
import 'package:eguardimmo/features/agency/money/accounting/models/ledger_kind.dart';
import 'package:eguardimmo/features/agency/money/accounting/models/ledger_options.dart';
import 'package:eguardimmo/features/agency/money/accounting/models/ledger_row.dart';
import 'package:eguardimmo/features/agency/money/accounting/models/ledger_summary.dart';
import 'package:eguardimmo/features/agency/money/accounting/models/ledger_view.dart';
import 'package:eguardimmo/features/agency/money/accounting/models/line_filters.dart';
import 'package:eguardimmo/features/agency/money/accounting/models/sub_account.dart';
import 'package:flutter_test/flutter_test.dart';

import 'accounting_fixtures.dart';

void main() {
  test('comptes : soldes par devise et mouvements alignés', () {
    final account = LedgerAccount.fromJson(
      (accountsBody()['data']! as List<Object?>).first! as Map<String, Object?>,
    );
    expect(account.title, '411000 · Locataires');
    expect(account.currencies, {'EUR'});
    expect(account.balanceIn('EUR')?.minor, 70000);
    expect(account.balanceIn('XOF'), isNull);
    expect(account.movementIn('EUR')?.closing.minor, 70000);
  });

  test('synthèse : montants entiers et date des lignes non lettrées', () {
    final summary = LedgerSummary.fromJson(
      (summaryBody()['data']! as Map<String, Object?>),
    );
    expect(summary.tenantDebts.minor, 70000);
    expect(summary.debtorAccounts, 2);
    expect(summary.unmatchedCount, 3);
    expect(summary.unmatchedSince, DateTime(2026, 1, 5));
  });

  test('grand livre : groupes par tiers, lignes et totaux du serveur', () {
    final ledger = AccountLedger.fromJson(Json.data(ledgerBody(), 'test'));
    expect(ledger.normalSide, 'debit');
    expect(ledger.lineCount, 4);
    expect(ledger.groups.first.title, 'Camille Hernandez');
    expect(ledger.groups.last.title, 'Julien Martin');
    expect(ledger.closing.minor, 89500);
    expect(ledger.groups.first.lines.first.match, isNull);
  });

  test('grand livre vide : aucun groupe, totaux à zéro', () {
    final ledger = AccountLedger.fromJson(
      Json.data(ledgerBody(empty: true), 'test'),
    );
    expect(ledger.lineCount, 0);
    expect(ledger.closing.isZero, isTrue);
  });

  test('grand livre : nature d’une écriture selon le journal et le sens', () {
    LedgerKind kind(String journal, {bool debit = true}) =>
        LedgerKind.of(journal: journal, debit: debit);
    expect(kind('rent'), LedgerKind.call);
    expect(kind('fees'), LedgerKind.call);
    expect(kind('rent', debit: false), LedgerKind.reversal);
    expect(kind('bank', debit: false), LedgerKind.payment);
    expect(kind('adjustments'), LedgerKind.reversal);
    expect(kind('recovery'), LedgerKind.fee);
    expect(kind('purchases'), LedgerKind.charge);
    expect(LedgerKind.fee.origin, 'Frais de recouvrement');
  });

  test('grand livre : lignes à plat avec tiers, compte et libellés', () {
    final rows = LedgerRow.allOf(
      AccountLedger.fromJson(Json.data(ledgerBody(), 'test')),
    );
    expect(rows.map((row) => row.line.id), [lineA, lineB, lineC, lineD]);
    expect(rows.first.who, 'Camille Hernandez');
    expect(rows.first.whoLabel, 'Locataire');
    expect(rows[1].isDebit, isFalse);
    expect(rows[1].amount.minor, 35000);
    final charges = LedgerRow.allOf(
      AccountLedger.fromJson(Json.data(chargesLedgerBody(), 'test')),
    );
    expect(charges.single.who, 'Charges générales');
    expect(charges.single.whoLabel, 'Compte');
    expect(charges.single.kind, LedgerKind.charge);
  });

  test(
    'grand livre : totaux des lignes affichées, solde = débits - crédits',
    () {
      final rows = LedgerRow.allOf(
        AccountLedger.fromJson(Json.data(ledgerBody(), 'test')),
      );
      final view = LedgerView.of(rows, 'EUR');
      expect(view.debit.minor, 124500);
      expect(view.credit.minor, 35000);
      expect(view.balance.minor, 89500);
      expect(LedgerView.of(const [], 'EUR').balance.isZero, isTrue);
    },
  );

  test('réglages du grand livre : année en cours et période inversée', () {
    final options = LedgerOptions.defaults(DateTime(2026, 12, 21, 10));
    expect(options.from, DateTime(2026));
    expect(options.to, DateTime(2026, 12, 21));
    expect(options.fees, isTrue);
    expect(options.charges, isFalse);
    expect(options.periodDays, 354);
    expect(options.periodIsInvalid, isFalse);
    expect(options.copyWith(from: DateTime(2027)).periodIsInvalid, isTrue);
    expect(options.copyWith(), options);
  });

  test('lignes : sens, lettrage et totaux de page', () {
    final page = LinePage.fromBody(linesBody(), 'lignes');
    expect(page.lines, hasLength(3));
    expect(page.lines.first.isDebit, isTrue);
    expect(page.lines[1].isDebit, isFalse);
    expect(page.lines[1].amount.minor, 70000);
    expect(page.lines.last.match?.code, 'A0001');
    expect(page.totals.total, 3);
    expect(page.totals.hasMoreAfter(3), isFalse);
    expect(page.totals.hasMoreAfter(2), isTrue);
  });

  test('écriture : lignes, origine et contre-passation', () {
    final entry = JournalEntry.fromJson(entryJson(reversalOf: entryId));
    expect(entry.sourceType, 'installment');
    expect(entry.isReversal, isTrue);
    expect(entry.lines, hasLength(2));
    expect(entry.lines.first.isDebit, isTrue);
    expect(entry.lines.first.itemType, 'rent');
    expect(entry.lines.last.itemType, isNull);
    expect(entry.postedAt.isUtc, isTrue);
  });

  test('écriture de liste : nombre de lignes sans détail', () {
    final entry = JournalEntry.fromJson(entryJson(withLines: false));
    expect(entry.linesCount, 2);
    expect(entry.lines, isEmpty);
  });

  test('tiers : nom absent affiché par défaut, pagination déduite', () {
    final page = PartyBalancePage.fromBody(partiesBody(total: 30));
    expect(page.items.single.party.displayName, 'Tiers sans nom');
    expect(page.hasMore, isTrue);
    expect(PartyBalancePage.fromBody(partiesBody()).hasMore, isFalse);
  });

  test('situation du bail : synthèse, mouvements et dernier paiement', () {
    final movements = LeaseMovements.fromBody(movementsBody());
    expect(movements.summary.balance.minor, 35000);
    expect(movements.summary.lastPaymentOn, DateTime(2026, 12, 5));
    expect(movements.lines.first.balance?.minor, 70000);
    expect(movements.closing.minor, 35000);
    final next = LeaseMovements.fromBody(movementsBody(page: 2));
    expect(movements.append(next).lines, hasLength(4));
  });

  test('périodes : mois et clôture', () {
    final period = AccountingPeriod.fromJson(
      ((periodsBody()['data']! as List<Object?>).single!
          as Map<String, Object?>),
    );
    expect(period.year, 2026);
    expect(period.month, 10);
    expect(period.endExclusive, DateTime(2026, 11));
  });

  test(
    'réponse mal formée : erreur explicite, jamais une valeur par défaut',
    () {
      expect(
        () => LinePage.fromBody({
          'data': {'lines': 'x'},
        }, 'lignes'),
        throwsA(isA<Object>()),
      );
      final broken = journalLine()..remove('debit');
      expect(() => JournalLine.fromJson(broken), throwsA(isA<Object>()));
    },
  );

  group('filtres de lignes', () {
    test('requête : seuls les filtres actifs, journaux indexés et triés', () {
      final filters = LineFilters(
        currency: 'EUR',
        from: DateTime(2026),
        to: DateTime(2026, 12, 31),
        accountId: receivableId,
        journals: const {'rent', 'bank'},
        lettering: Lettering.open,
        side: SideFilter.credit,
        amountMin: 1000,
        amountMax: 99900,
        query: ' loyer ',
        searchIn: SearchField.text,
      );
      expect(filters.toQuery(page: 2, perPage: 100), {
        'currency': 'EUR',
        'page': 2,
        'per_page': 100,
        'from': '2026-01-01',
        'to': '2026-12-31',
        'account': receivableId,
        'journals[0]': 'bank',
        'journals[1]': 'rent',
        'lettering': 'open',
        'side': 'credit',
        'amount_min': 1000,
        'amount_max': 99900,
        'q': 'loyer',
        'in': 'label',
      });
      expect(filters.activeCount, 6);
    });

    test('sans filtre : devise et pagination seulement', () {
      expect(const LineFilters(currency: 'XOF').toQuery(page: 1, perPage: 25), {
        'currency': 'XOF',
        'page': 1,
        'per_page': 25,
      });
    });

    test('période inversée détectée, retrait du compte efface le tiers', () {
      final inverted = LineFilters(
        currency: 'EUR',
        from: DateTime(2026, 12),
        to: DateTime(2026, 1),
      );
      expect(inverted.periodIsInvalid, isTrue);
      final cleared = const LineFilters(
        currency: 'EUR',
        accountId: receivableId,
        partyId: partyId,
      ).copyWith(clearAccount: true);
      expect(cleared.accountId, isNull);
      expect(cleared.partyId, isNull);
    });

    test('montants : le remplacement peut les retirer', () {
      final filters = const LineFilters(
        currency: 'EUR',
        amountMin: 100,
      ).copyWith(replaceAmounts: true);
      expect(filters.amountMin, isNull);
    });
  });
}
