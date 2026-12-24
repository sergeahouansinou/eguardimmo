import '../../../../../core/models/money.dart';
import 'invoice_detail.dart';
import 'invoice_parts.dart';
import 'quantity.dart';

/// Totaux d'un avoir avant émission : indicatifs, le serveur recalcule tout
/// sur les prix et taux de la facture d'origine.
class const CreditPreview({
  required final Money net,
  required final Money tax,
  required final Money gross,
}) {}

/// Facture à créditer avec ce que les avoirs déjà émis ont consommé, ligne
/// par ligne (quantité et net) : indication d'affichage, le serveur contrôle
/// les plafonds.
class const CreditNoteContext({
  required final InvoiceDetail invoice,
  required final Map<String, int> creditedMilli,
  required final Map<String, int> creditedNet,
  required final int creditedGross,
}) {
  factory CreditNoteContext.of(
    InvoiceDetail invoice,
    List<InvoiceDetail> creditNotes,
  ) {
    final milli = <String, int>{};
    final net = <String, int>{};
    var gross = 0;
    for (final note in creditNotes) {
      gross += note.totalGross.minor;
      for (final line in note.lines) {
        final origin = line.creditedLineId;
        if (origin == null) continue;
        milli.update(
          origin,
          (sum) => sum + line.quantityMilli,
          ifAbsent: () => line.quantityMilli,
        );
        net.update(
          origin,
          (sum) => sum + line.netAmount,
          ifAbsent: () => line.netAmount,
        );
      }
    }
    return CreditNoteContext(
      invoice: invoice,
      creditedMilli: milli,
      creditedNet: net,
      creditedGross: gross,
    );
  }

  String get currency => invoice.currency;

  int remainingMilli(InvoiceLine line) =>
      line.quantityMilli - (creditedMilli[line.id] ?? 0);

  /// Avoir total : toutes les quantités restantes, TTC de la facture moins
  /// les avoirs déjà émis.
  Money get fullGross =>
      Money(invoice.totalGross.minor - creditedGross, currency);

  /// Pas d'un bouton « + » : une unité, ou le reste d'une quantité fractionnaire.
  int step(InvoiceLine line, int current, int direction) {
    final remaining = remainingMilli(line);
    final next = current + direction * 1000;
    return next < 0 ? 0 : (next > remaining ? remaining : next);
  }

  CreditPreview partial(Map<String, int> quantities) {
    final bases = <(String, int), int>{};
    var net = 0;
    for (final line in invoice.lines) {
      final quantity = quantities[line.id] ?? 0;
      if (quantity <= 0) continue;
      final remainingNet = line.netAmount - (creditedNet[line.id] ?? 0);
      final lineNet = quantity == remainingMilli(line)
          ? remainingNet
          : _min(remainingNet, Milli.lineNet(line.unitPrice, quantity));
      net += lineNet;
      bases.update(
        (line.taxCategory.key, line.taxRatePcm),
        (sum) => sum + lineNet,
        ifAbsent: () => lineNet,
      );
    }
    var tax = 0;
    for (final MapEntry(:key, :value) in bases.entries) {
      tax += (value * key.$2 + 50000) ~/ 100000;
    }
    return CreditPreview(
      net: Money(net, currency),
      tax: Money(tax, currency),
      gross: Money(net + tax, currency),
    );
  }

  static int _min(int a, int b) => a < b ? a : b;
}
