enum StockCategory(
  final String key,
  final String label, [
  final String? shortLabel,
]) {
  cleaning('cleaning', 'Nettoyage'),
  linen('linen', 'Linge'),
  toilet('toilet', 'Toilettes'),
  kitchen('kitchen', 'Cuisine'),
  office('office', 'Bureau'),
  tools('tools', 'Outils'),
  electronics('electronics', 'Électronique', 'Électro.'),
  furniture('furniture', 'Mobilier'),
  safety('safety', 'Sécurité'),
  other('other', 'Autre');

  String get cardLabel => shortLabel ?? label;

  static StockCategory parse(String value) => values.firstWhere(
    (category) => category.key == value,
    orElse: () => throw FormatException('Catégorie de stock inconnue : $value'),
  );
}
