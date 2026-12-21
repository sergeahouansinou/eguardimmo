import '../../../../../core/display/list_display_options.dart';
import '../models/invoice_row.dart';

int _text(String? a, String? b) =>
    ListDisplaySpec.fold(a ?? '').compareTo(ListDisplaySpec.fold(b ?? ''));

int _day(DateTime? a, DateTime? b) {
  if (a == null || b == null) return a == b ? 0 : (a == null ? -1 : 1);
  return a.compareTo(b);
}

List<SortOption<InvoiceRow>> _sorts({required String dateLabel}) => [
  SortOption(
    id: 'emission',
    label: dateLabel,
    compare: (a, b) => _day(a.issuedOn, b.issuedOn),
    ascendingLabel: 'Du plus ancien au plus récent',
    descendingLabel: 'Du plus récent au plus ancien',
  ),
  SortOption(
    id: 'montant',
    label: 'Montant TTC',
    compare: (a, b) => a.totalGross.minor.compareTo(b.totalGross.minor),
    ascendingLabel: 'Du plus petit au plus grand',
    descendingLabel: 'Du plus grand au plus petit',
  ),
  SortOption(
    id: 'echeance',
    label: 'Échéance',
    compare: (a, b) => _day(a.dueOn, b.dueOn),
    ascendingLabel: 'Du plus ancien au plus récent',
    descendingLabel: 'Du plus récent au plus ancien',
  ),
  SortOption(
    id: 'destinataire',
    label: 'Destinataire',
    compare: (a, b) => _text(a.recipientName, b.recipientName),
    ascendingLabel: 'De A à Z',
    descendingLabel: 'De Z à A',
  ),
  SortOption(
    id: 'numero',
    label: 'Numéro',
    compare: (a, b) => _text(a.number, b.number),
    ascendingLabel: 'Du plus petit au plus grand',
    descendingLabel: 'Du plus grand au plus petit',
  ),
];

/// Tri et présentation locaux ; statut, période et recherche vont au serveur.
final invoicesDisplay = ListDisplaySpec<InvoiceRow>(
  screenId: 'agence.factures',
  defaultAscending: false,
  sorts: _sorts(dateLabel: 'Date d’émission'),
  searchText: (row) => [row.number, row.recipientName, row.subject],
  searchHint: 'Numéro, destinataire, désignation',
);

final creditNotesDisplay = ListDisplaySpec<InvoiceRow>(
  screenId: 'agence.avoirs',
  defaultAscending: false,
  sorts: _sorts(dateLabel: 'Date d’émission'),
  searchText: (row) => [row.number, row.recipientName, row.subject],
  searchHint: 'Numéro, destinataire, désignation',
);
