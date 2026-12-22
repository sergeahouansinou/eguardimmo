class const UnitFormProblems({
  final String? property,
  final String? reference,
  final String? floor,
  final String? surface,
  final String? composition,
  final String? parent,
}) {
  bool get any =>
      property != null ||
      reference != null ||
      floor != null ||
      surface != null ||
      composition != null ||
      parent != null;
}

/// Saisie brute du formulaire d'un lot et son contrôle local ; le serveur
/// revérifie tout. Les messages suivent la planche du mode (création ou
/// modification).
class const UnitFormInput({
  required final bool edition,
  required final String reference,
  required final String floor,
  required final String surface,
  required final bool hasProperty,
  required final bool annex,
  required final bool hasParent,
  final String rooms = '',
  final String bedrooms = '',
  final String bathrooms = '',
  final String year = '',
  final bool residential = false,
}) {
  static const referenceLimit = 60;
  static const surfaceMaxHundredths = 9999999;
  static final RegExp _integer = RegExp(r'^-?\d+$');
  static final RegExp _surface = RegExp(r'^(\d+)(?:[.,](\d{1,2}))?$');

  static int? integer(String text) {
    final value = text.trim();
    return _integer.hasMatch(value) ? int.tryParse(value) : null;
  }

  static int? surfaceHundredths(String text) {
    final match = _surface.firstMatch(text.trim());
    if (match == null) return null;
    final whole = int.tryParse(match.group(1)!);
    if (whole == null) return null;
    final fraction = (match.group(2) ?? '').padRight(2, '0');
    return whole * 100 + int.parse(fraction);
  }

  static String successor(String reference) {
    final match = RegExp(r'^(.*?)(\d+)$').firstMatch(reference.trim());
    if (match == null) return '';
    final digits = match.group(2)!;
    final next = (int.parse(digits) + 1).toString().padLeft(digits.length, '0');
    return '${match.group(1)}$next';
  }

  int? get floorValue => floor.trim().isEmpty ? null : integer(floor);

  int? get surfaceValue =>
      surface.trim().isEmpty ? null : surfaceHundredths(surface);

  int get missing => (hasProperty ? 0 : 1) + (reference.trim().isEmpty ? 1 : 0);

  UnitFormProblems problems() {
    final ref = reference.trim();
    final floorText = floor.trim();
    final surfaceText = surface.trim();
    final surfaceNumber = surfaceHundredths(surfaceText);
    return UnitFormProblems(
      property: hasProperty ? null : 'Choisissez une propriété',
      reference: ref.isEmpty
          ? (edition ? 'La référence est requise' : 'Ce champ est requis')
          : ref.length > referenceLimit
          ? 'La référence est limitée à $referenceLimit caractères'
          : null,
      floor: floorText.isNotEmpty && !_floorValid(floorText)
          ? (edition
                ? 'L’étage doit être compris entre -20 et 300.'
                : 'Étage compris entre -20 et 300')
          : null,
      surface: surfaceText.isEmpty
          ? null
          : surfaceNumber == null || (!edition && surfaceNumber == 0)
          ? (edition
                ? 'Superficie invalide (exemple : 25,5)'
                : 'Superficie supérieure à 0')
          : surfaceNumber > surfaceMaxHundredths
          ? 'La superficie ne peut pas dépasser 99 999,99 m²'
          : null,
      composition: residential && !_compositionValid
          ? 'Valeurs invalides : nombres entiers, année entre 1000 et 2200'
          : null,
      parent: annex && !hasParent ? 'Choisissez l’unité de rattachement' : null,
    );
  }

  static bool _floorValid(String text) {
    final value = integer(text);
    return value != null && value >= -20 && value <= 300;
  }

  bool get _compositionValid {
    bool ok(String text, int max) {
      final value = text.trim();
      if (value.isEmpty) return true;
      final number = integer(value);
      return number != null && number >= 0 && number <= max;
    }

    final yearText = year.trim();
    final yearNumber = integer(yearText);
    return ok(rooms, 100) &&
        ok(bedrooms, 100) &&
        ok(bathrooms, 50) &&
        (yearText.isEmpty ||
            (yearNumber != null && yearNumber >= 1000 && yearNumber <= 2200));
  }
}
