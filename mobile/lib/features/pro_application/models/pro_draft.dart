import 'dart:typed_data';

import 'pro_enums.dart';

typedef ProFile = ({Uint8List bytes, String name, String mimeType});

/// Brouillon de l'assistant : texte tel que saisi, pièces choisies sur
/// l'appareil. Rien n'est envoyé avant l'étape finale. `onRecord` liste les
/// pièces déjà déposées par une demande précédente (correction).
class ProDraft({
  var String firstName = '',
  var String lastName = '',
  var ProKind kind = ProKind.agency,
  var String name = '',
  var String email = '',
  var ProSector sector = ProSector.realEstate,
  var String sectorOther = '',
  var String siren = '',
  var String siret = '',
  var String phone = '',
  var String addressLine = '',
  var String postalCode = '',
  var String city = '',
  var String professionalCardNumber = '',
  var VatRegime vatRegime = VatRegime.normal,
  var bool accepted = false,
  var Set<ProDocument> onRecord = const {},
}) {
  final Map<ProDocument, ProFile> files = {};

  bool has(ProDocument document) =>
      files.containsKey(document) || onRecord.contains(document);
}
