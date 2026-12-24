import 'package:flutter/widgets.dart';

import '../../../models/legal_identity.dart';
import '../../../models/organization.dart';
import '../../../widgets/legal_validators.dart';
import 'agency_edit_spec.dart';

/// Saisie de la planche 164 : un contrôleur par champ, contrôles locaux et
/// reconstruction de l'identité légale à envoyer.
class AgencyEditDraft(final Map<EditKey, TextEditingController> _fields) {
  factory AgencyEditDraft.from(Organization organization, LegalIdentity? base) {
    final values = <EditKey, String>{
      EditKey.legal: base?.legalName ?? organization.name,
      EditKey.form: base?.legalForm ?? '',
      EditKey.siren: base?.siren ?? '',
      EditKey.siret: base?.siret ?? '',
      EditKey.tva: base?.vatNumber ?? '',
      EditKey.carte: base?.professionalCardNumber ?? '',
      EditKey.adr: base?.address.line1 ?? '',
      EditKey.cp: base?.address.postalCode ?? '',
      EditKey.ville: base?.address.city ?? '',
      EditKey.mail: base?.contactEmail ?? '',
      EditKey.tel: base?.phone ?? '',
    };
    return AgencyEditDraft({
      for (final key in EditKey.values)
        key: TextEditingController(text: values[key] ?? ''),
    });
  }

  TextEditingController controller(EditKey key) => _fields[key]!;

  String text(EditKey key) => _fields[key]!.text.trim();

  Map<EditKey, String> errors() => {
    for (final field in AgencyEditSpec.all)
      field.key: ?field.validator?.call(text(field.key)),
  };

  /// Libellés des champs saisis que le serveur ne conserve pas.
  List<String> unsavedLabels() => [
    for (final field in AgencyEditSpec.all)
      if (!field.saved && text(field.key).isNotEmpty) field.label,
  ];

  LegalIdentity identity(Organization organization, LegalIdentity? base) {
    final siren = text(EditKey.siren).replaceAll(RegExp(r'\s'), '');
    final address = LegalAddress(
      line1: text(EditKey.adr),
      line2: base?.address.line2,
      postalCode: text(EditKey.cp),
      city: text(EditKey.ville),
      country: base?.address.country ?? organization.country,
    );
    final current =
        base ??
        LegalIdentity.initial(
          legalName: text(EditKey.legal),
          address: address,
          siren: siren,
        );
    return current
        .withCompany(
          legalName: text(EditKey.legal),
          legalForm: LegalValidators.clean(text(EditKey.form)),
          siren: siren,
          siret: LegalValidators.clean(
            text(EditKey.siret).replaceAll(RegExp(r'\s'), ''),
          ),
          registryCity: current.registryCity,
          shareCapital: current.shareCapital,
        )
        .withAddress(address)
        .withContact(
          phone: LegalValidators.clean(text(EditKey.tel)),
          contactEmail: LegalValidators.clean(text(EditKey.mail)),
        )
        .withTax(
          vatNumber: LegalValidators.clean(text(EditKey.tva))?.toUpperCase(),
          vatRegime: current.vatRegime,
          vatOnDebits: current.vatOnDebits,
          paymentTermsDays: current.paymentTermsDays,
        )
        .withProfessional(
          cardNumber: LegalValidators.clean(text(EditKey.carte)),
          cardIssuer: current.professionalCardIssuer,
          guaranteeProvider: current.guaranteeProvider,
          guaranteeAmount: current.guaranteeAmount,
        );
  }

  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
  }
}
