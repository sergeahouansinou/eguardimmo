import 'package:eguardimmo/features/agency/money/rent/models/installment.dart';
import 'package:eguardimmo/features/agency/money/rent/models/lease_balance.dart';
import 'package:eguardimmo/features/agency/money/rent/models/lease_info.dart';
import 'package:eguardimmo/features/agency/money/rent/models/rent_batches.dart';
import 'package:eguardimmo/features/agency/money/rent/models/rent_enums.dart';
import 'package:eguardimmo/features/agency/money/rent/models/rent_overview.dart';
import 'package:eguardimmo/features/agency/money/rent/models/rent_payment.dart';
import 'package:eguardimmo/features/agency/money/rent/models/rent_receipt.dart';
import 'package:flutter_test/flutter_test.dart';

import 'rent_fixtures.dart';

void main() {
  test('échéance : montants, lignes, avis et états lus tels que le serveur les donne', () {
    final item = Installment.fromJson(installmentJson(withLines: true));
    expect(item.status, InstallmentStatus.partiallyPaid);
    expect(item.isOverdue, isTrue);
    expect(item.total.minor, 65000);
    expect(item.outstanding?.minor, 35000);
    expect(item.notice?.number, 'AV-2026-0001');
    expect(item.receipt, isNull);
    expect(item.receiptState, ReceiptState.notDue);
    expect(item.lines.single.label, 'Loyer de décembre 2026');
    expect(item.canRecordPayment, isTrue);
    expect(item.canIssueNotice, isFalse);
  });

  test('échéance de la liste : sans lignes', () {
    final item = Installment.fromJson(installmentJson());
    expect(item.lines, isEmpty);
  });

  test('statut inconnu : erreur franche, pas de valeur par défaut', () {
    expect(
      () => Installment.fromJson(installmentJson(status: 'frozen')),
      throwsFormatException,
    );
  });

  test('montant non entier : refusé', () {
    final broken = installmentJson()
      ..['amounts'] = {
        'rent': {'amount': 650.5, 'currency': 'EUR'},
        'charges': money(0),
        'vat': money(0),
        'total': money(65000),
      };
    expect(() => Installment.fromJson(broken), throwsFormatException);
  });

  test('paiement : imputations, avance et quittances d’enregistrement', () {
    final payment = RentPayment.fromJson(
      paymentJson(receipts: {installmentId: 'issued'}, replayed: true),
    );
    expect(payment.method, PaymentMethod.transfer);
    expect(payment.amount.minor, 30000);
    expect(payment.allocations.single.installmentId, installmentId);
    expect(payment.advance?.isZero, isTrue);
    expect(payment.receipts[installmentId], ReceiptState.issued);
    expect(payment.replayed, isTrue);
    expect(payment.canCancel, isTrue);
  });

  test('paiement annulé : motif lu, non annulable', () {
    final payment = RentPayment.fromJson(
      paymentJson(status: 'cancelled', withAllocations: false),
    );
    expect(payment.isCancelled, isTrue);
    expect(payment.cancellationReason, 'Erreur de saisie');
    expect(payment.canCancel, isFalse);
  });

  test('quittance et quittance annulée', () {
    final valid = RentReceipt.fromJson(receiptJson());
    expect(valid.number, 'QT-2026-0001');
    expect(valid.tenantLabel, 'Camille Hernandez');
    expect(valid.unitLabel, 'Résidence Le Roux · LOT-49335');
    expect(valid.isVoid, isFalse);
    final voided = RentReceipt.fromJson(receiptJson(isVoid: true));
    expect(voided.isVoid, isTrue);
    expect(voided.voidReason, 'Paiement annulé');
  });

  test('loyers du mois : lignes, totaux et compteurs d’onglets', () {
    final page = OverviewPage.fromJson(overviewJson());
    expect(page.rows.single.tenantName, 'Camille Hernandez');
    expect(page.rows.single.outstanding.minor, 35000);
    expect(page.kpis.called.minor, 65000);
    expect(page.kpis.ratePercent, 46);
    expect(page.kpis.outstandingCount, 1);
    expect(page.tabs.unpaid, 1);
    expect(page.lastPage, 1);
  });

  test('solde du bail', () {
    final value = LeaseBalance.fromJson(
      (balanceJson(advance: 5000)['data']! as Map<String, Object?>),
    );
    expect(value.balance.minor, 35000);
    expect(value.advance.minor, 5000);
    expect(value.oldestUnpaidDueDate, DateTime(2026, 12, 5));
  });

  test('bail : locataire, lot, devise', () {
    final lease = LeaseInfo.fromJson(leaseSummary());
    expect(lease.currency, 'EUR');
    expect(lease.tenantLabel, 'Camille Hernandez');
    expect(lease.title, 'Camille Hernandez · BL-2026-71891');
    final directory = LeaseDirectory({lease.id: lease});
    expect(directory.tenantOf(lease.id), 'Camille Hernandez');
    expect(directory.unitOf('inconnu'), isNull);
  });

  test('bilans d’émission', () {
    final report = BatchReport.fromJson({
      'issued': 2,
      'failed': [
        {'installment_id': installmentId, 'error': 'Service PDF indisponible'},
      ],
      'remaining': true,
    });
    expect(report.issued, 2);
    expect(report.failures.single.error, 'Service PDF indisponible');
    expect(report.summary, contains('2 émissions'));
    expect(report.summary, contains('1 échec'));
    expect(
      GenerationReport.fromJson({'created': 0, 'existing': 3}).summary,
      'Aucune échéance à générer : 3 déjà présentes.',
    );
  });
}
