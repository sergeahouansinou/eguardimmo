import '../../../../../core/widgets/status_pill.dart';
import '../models/invoice_detail.dart';
import '../models/invoice_enums.dart';
import '../models/invoice_row.dart';

abstract final class InvoiceLabels() {
  static PillTone stateTone(InvoiceState state) => switch (state) {
    InvoiceState.draft || InvoiceState.cancelled => PillTone.neutral,
    InvoiceState.sent || InvoiceState.creditNote => PillTone.info,
    InvoiceState.overdue => PillTone.danger,
    InvoiceState.paid => PillTone.success,
  };

  static PillTone rowTone(InvoiceRow row) => stateTone(row.state);

  /// Pastille de statut d'une facture dans la liste : « Émise », « Partielle »…
  static String badge(InvoiceStatus status) => switch (status) {
    InvoiceStatus.draft => 'Brouillon',
    InvoiceStatus.issued => 'Émise',
    InvoiceStatus.partiallyPaid => 'Partielle',
    InvoiceStatus.paid => 'Payée',
    InvoiceStatus.cancelled => 'Annulée',
    InvoiceStatus.discarded => 'Abandonnée',
  };

  static PillTone badgeTone(InvoiceStatus status) => switch (status) {
    InvoiceStatus.draft ||
    InvoiceStatus.cancelled ||
    InvoiceStatus.discarded => PillTone.neutral,
    InvoiceStatus.issued => PillTone.warning,
    InvoiceStatus.partiallyPaid => PillTone.info,
    InvoiceStatus.paid => PillTone.success,
  };

  /// Libellé du statut d'une pièce lue en détail : « En retard » seulement
  /// quand le serveur a marqué la facture (jamais déduit des dates).
  static String detailStatus(InvoiceDetail invoice) {
    if (invoice.isCreditNote) {
      return invoice.status == InvoiceStatus.cancelled
          ? 'Avoir annulé'
          : 'Avoir émis';
    }
    return isOverdue(invoice) ? 'En retard' : invoice.status.label;
  }

  static bool isOverdue(InvoiceDetail invoice) =>
      invoice.status.isOpen && invoice.overdueFlaggedAt != null;

  static PillTone detailTone(InvoiceDetail invoice) {
    if (invoice.isCreditNote) return PillTone.info;
    if (isOverdue(invoice)) return PillTone.danger;
    return switch (invoice.status) {
      InvoiceStatus.draft ||
      InvoiceStatus.cancelled ||
      InvoiceStatus.discarded => PillTone.neutral,
      InvoiceStatus.issued || InvoiceStatus.partiallyPaid => PillTone.info,
      InvoiceStatus.paid => PillTone.success,
    };
  }
}
