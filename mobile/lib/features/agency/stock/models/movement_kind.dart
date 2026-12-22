enum MovementKind(
  final String key,
  final String label,
  final String plural,
  final int sign,
) {
  entry('in', 'Entrée', 'Entrées', 1),
  exit('out', 'Sortie', 'Sorties', -1),
  adjust('adjust', 'Ajustement', 'Ajustements', 0),
  transfer('transfer', 'Transfert', 'Transferts', -1),
  loss('loss', 'Perte', 'Pertes', -1),
  returned('return', 'Retour', 'Retours', 1);

  bool get isAbsolute => this == adjust;

  bool get removesStock => sign < 0;

  static MovementKind parse(String value) => values.firstWhere(
    (kind) => kind.key == value,
    orElse: () => throw FormatException('Type de mouvement inconnu : $value'),
  );
}
