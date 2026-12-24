import 'package:flutter/widgets.dart';

import '../../models/pro_draft.dart';

/// Contrôleurs de saisie de l'assistant, amorcés avec le brouillon et
/// conservés d'une étape à l'autre.
class WizardControllers(final ProDraft draft) {
  late final firstName = TextEditingController(text: draft.firstName);
  late final lastName = TextEditingController(text: draft.lastName);
  late final name = TextEditingController(text: draft.name);
  late final email = TextEditingController(text: draft.email);
  late final sectorOther = TextEditingController(text: draft.sectorOther);
  late final siren = TextEditingController(text: draft.siren);
  late final siret = TextEditingController(text: draft.siret);
  late final phone = TextEditingController(text: draft.phone);
  late final addressLine = TextEditingController(text: draft.addressLine);
  late final postalCode = TextEditingController(text: draft.postalCode);
  late final city = TextEditingController(text: draft.city);
  late final card = TextEditingController(text: draft.professionalCardNumber);

  void dispose() {
    for (final controller in [
      firstName,
      lastName,
      name,
      email,
      sectorOther,
      siren,
      siret,
      phone,
      addressLine,
      postalCode,
      city,
      card,
    ]) {
      controller.dispose();
    }
  }
}
