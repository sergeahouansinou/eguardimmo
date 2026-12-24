import '../../../../../core/utils/formatters.dart';
import '../../../org_ui/ag_badge.dart';
import '../models/bank_enums.dart';
import '../models/bank_line.dart';

/// Libellé du type de cible d'une suggestion (le serveur ne donne pas de titre).
String targetKind(SuggestionTarget target) => switch (target.type) {
  'lease' => 'Bail',
  'invoice' => 'Quittance ou facture',
  'journal_line' => 'Écriture',
  _ => 'Cible',
};

AgTone confidenceTone(Confidence confidence) => switch (confidence) {
  Confidence.exact => AgTone.ok,
  Confidence.strong => AgTone.info,
  Confidence.weak => AgTone.warn,
};

/// Montant que couvre une suggestion : somme de ses cibles, ou le mouvement
/// entier quand l'action n'en désigne aucune (frais, ignorer).
int suggestionMinor(BankSuggestion suggestion, BankLine line) {
  if (suggestion.targets.isEmpty) return line.amount.minor.abs();
  return suggestion.targets.fold<int>(0, (sum, t) => sum + t.amount.abs());
}

String suggestionKinds(BankSuggestion suggestion) {
  final kinds = <String>{for (final t in suggestion.targets) targetKind(t)};
  return kinds.isEmpty ? suggestion.action.label : kinds.join(' · ');
}

String bookLineSubtitle(BookLine entry) =>
    '${entry.entryReference} · ${Formatters.dateLong(entry.entryDate)}';

bool bookLineMatches(BookLine entry, String query) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return true;
  return '${entry.entryLabel} ${entry.entryReference} ${entry.relation ?? ''}'
      .toLowerCase()
      .contains(needle);
}
