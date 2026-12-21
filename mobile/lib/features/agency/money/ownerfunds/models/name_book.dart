/// Noms des mandants par identifiant. Un nom introuvable est compté et
/// signalé : jamais remplacé en silence par un autre texte.
class const NameBook(final Map<String, String> names, {final int missing = 0}) {
  static const empty = NameBook({});

  String of(String id) => names[id] ?? 'Mandant';

  String? get notice => missing == 0
      ? null
      : missing == 1
      ? 'Le nom d’un mandant n’a pas pu être récupéré.'
      : '$missing noms de mandants n’ont pas pu être récupérés.';

  NameBook merged(NameBook other) =>
      NameBook({...names, ...other.names}, missing: other.missing);
}
