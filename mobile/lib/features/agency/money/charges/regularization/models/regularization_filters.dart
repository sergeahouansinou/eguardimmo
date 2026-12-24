import '../../common/models/charges_enums.dart';
import 'statement_overview.dart';

enum BalanceKind(final String label) {
  all('Tous'),
  claim('Complément'),
  refund('Rembours.'),
  balanced('Équilibré');

  bool matches(StatementRow row) => switch (this) {
    all => true,
    claim => row.balance.minor > 0,
    refund => row.balance.minor < 0,
    balanced => row.balance.minor == 0,
  };
}

/// Le serveur ne filtre que par onglet (brouillon, émis, soldé) : « À émettre »
/// et « Échecs » partagent l'onglet des brouillons et se distinguent par le
/// statut de chaque ligne.
enum RegularizationStatusFilter(final String label, final String tab) {
  all('Toutes', 'all'),
  toIssue('À émettre', 'draft'),
  issued('Émises', 'all'),
  failed('Échecs', 'draft');

  bool matches(StatementRow row) => switch (this) {
    all => true,
    toIssue => row.status == StatementStatus.computed,
    issued => row.status == StatementStatus.issued,
    failed => row.status == StatementStatus.failed,
  };

  bool get filtersRows => this != all;
}
