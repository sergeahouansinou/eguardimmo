/// Paliers de remboursement des trois politiques d'annulation, tels que le
/// serveur les applique : sert au texte du devis, qui ne les renvoie pas.
abstract final class CancellationPolicies() {
  static const _rules = <String, (String, int, int)>{
    'flexible': ('flexible', 1, 100),
    'moderate': ('modérée', 5, 100),
    'strict': ('stricte', 7, 50),
  };

  static String? quoteSentence(String policy) {
    final rule = _rules[policy];
    if (rule == null) return null;
    final (name, days, percent) = rule;
    final refund = percent == 100
        ? 'remboursement intégral'
        : 'remboursement de $percent %';
    return 'Annulation : politique $name, $refund jusqu’à '
        '$days jour${days > 1 ? 's' : ''} avant l’arrivée.';
  }

  static String label(String policy) => switch (policy) {
    'flexible' => 'Flexible',
    'moderate' => 'Modérée',
    'strict' => 'Stricte',
    _ => policy,
  };
}
