import '../../../../core/utils/json_reader.dart';

enum OwnershipNature(final String key, final String label) {
  full('full', 'Pleine propriété'),
  bare('bare', 'Nue-propriété'),
  usufruct('usufruct', 'Usufruit');

  static OwnershipNature parse(String key) {
    for (final nature in values) {
      if (nature.key == key) return nature;
    }
    throw FormatException('Nature de propriété inconnue : $key');
  }
}

class const Ownership({
  required final String id,
  required final String unitId,
  required final String partyId,
  required final int shareBp,
  required final OwnershipNature nature,
  required final DateTime validFrom,
  final DateTime? validTo,
}) {
  factory Ownership.fromJson(Map<String, Object?> json) => Ownership(
    id: Json.string(json, 'id'),
    unitId: Json.string(json, 'unit_id'),
    partyId: Json.string(json, 'party_id'),
    shareBp: Json.integer(json, 'share_bp'),
    nature: OwnershipNature.parse(Json.string(json, 'nature')),
    validFrom: Json.day(json, 'valid_from'),
    validTo: json['valid_to'] == null ? null : Json.day(json, 'valid_to'),
  );

  bool get isOpen => validTo == null;

  bool isInForceOn(DateTime day) {
    final end = validTo;
    return !validFrom.isAfter(day) && (end == null || end.isAfter(day));
  }

  String get shareText => sharePercent(shareBp);

  static String sharePercent(int basisPoints) {
    final whole = basisPoints ~/ 100;
    final fraction = basisPoints % 100;
    if (fraction == 0) return '$whole %';
    final digits = fraction
        .toString()
        .padLeft(2, '0')
        .replaceFirst(RegExp(r'0$'), '');
    return '$whole,$digits %';
  }
}

class const OwnershipRow({
  required final Ownership ownership,
  final String? partyName,
}) {}
