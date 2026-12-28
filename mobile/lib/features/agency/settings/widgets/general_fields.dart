import '../../organization/models/legal_identity.dart';
import '../../organization/models/minor_units.dart';
import '../../organization/models/organization.dart';
import '../models/general_settings.dart';
import 'settings_format.dart';

/// Un champ texte de la planche « Général » : clé, libellé, invite, et règles
/// de saisie (obligatoire, majuscules, chiffres seuls).
class const GeneralField(
  final String key,
  final String label,
  final String placeholder, {
  final bool required = false,
  final bool upper = false,
  final bool digits = false,
  final bool amount = false,
  final bool numeric = false,
}) {}

class const GeneralGroup(final String title, final List<GeneralField> fields) {}

abstract final class GeneralFields() {
  static const groups = [
    GeneralGroup('Identité légale', [
      GeneralField(
        'name',
        'Dénomination sociale',
        'Ex : Agence Mandat Sud',
        required: true,
      ),
      GeneralField(
        'form',
        'Forme juridique',
        'Ex : SAS, SARL, EI',
        upper: true,
      ),
      GeneralField(
        'siren',
        'SIREN',
        '9 chiffres',
        required: true,
        digits: true,
      ),
      GeneralField('siret', 'SIRET', '14 chiffres', digits: true),
      GeneralField(
        'tva',
        'N° de TVA intracommunautaire',
        'FR40812345678',
        upper: true,
      ),
      GeneralField('cap', 'Capital social', 'Ex : 50000', amount: true),
      GeneralField('rcs', 'Ville du RCS', 'Ex : Créteil'),
      GeneralField('adr', 'Adresse', 'Numéro et voie', required: true),
      GeneralField('cp', 'Code postal', '94450', required: true, numeric: true),
      GeneralField('ville', 'Ville', 'Limeil-Brévannes', required: true),
    ]),
    GeneralGroup('Carte professionnelle et garantie', [
      GeneralField(
        'card',
        'N° de carte professionnelle',
        'CPI 0000 0000 000 000 000',
        upper: true,
      ),
      GeneralField('cci', 'Délivrée par', 'Ex : CCI Paris Île-de-France'),
      GeneralField('gar', 'Garant financier', 'Nom de l’organisme'),
      GeneralField('gam', 'Montant garanti', 'Ex : 120000', amount: true),
    ]),
    GeneralGroup('Coordonnées bancaires', [
      GeneralField(
        'ti',
        'Titulaire du compte',
        'Nom et prénom ou raison sociale',
      ),
      GeneralField('iban', 'IBAN', 'FR76 …', upper: true),
      GeneralField('bic', 'BIC / SWIFT', 'BNPAFRPP', upper: true),
    ]),
  ];

  static final _siren = RegExp(r'^\d{9}$');
  static final _siret = RegExp(r'^\d{14}$');
  static final _vat = RegExp(r'^[A-Z]{2}[A-Z0-9]{2,12}$');
  static final _iban = RegExp(r'^[A-Z]{2}\d{2}[A-Z0-9]{11,30}$');
  static final _bic = RegExp(r'^[A-Z]{6}[A-Z0-9]{2}([A-Z0-9]{3})?$');

  static const timezones = [
    ('Europe/Paris', 'Europe/Paris (UTC+1)'),
    ('America/Guadeloupe', 'America/Guadeloupe (UTC-4)'),
    ('Indian/Reunion', 'Indian/Reunion (UTC+4)'),
    ('America/Toronto', 'America/Toronto (UTC-5)'),
  ];

  /// Les quatre fuseaux de la planche, plus celui de l'agence s'il en diffère.
  static List<(String, String)> timezoneOptions(String current) => [
    ...timezones,
    if (!timezones.any((zone) => zone.$1 == current)) (current, current),
  ];

  static String compactIban(String text) => text.replaceAll(' ', '');

  static String groupedIban(String? iban) {
    if (iban == null) return '';
    return [
      for (var i = 0; i < iban.length; i += 4)
        iban.substring(i, i + 4 > iban.length ? iban.length : i + 4),
    ].join(' ');
  }

  static String? clean(String text) {
    final trimmed = text.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Message d'erreur de la planche pour le champ [key], null s'il est valide.
  static String? error(String key, String text, {required String currency}) {
    final value = text.trim();
    String? pattern(RegExp re, String message, {bool optional = false}) =>
        (optional && value.isEmpty) || re.hasMatch(value) ? null : message;
    String? amount() =>
        value.isEmpty || MinorUnits.parse(value, currency: currency) != null
        ? null
        : 'Montant en ${currency == 'EUR' ? 'euros' : SettingsCurrency.symbol(currency)}, chiffres seuls.';
    return switch (key) {
      'name' ||
      'adr' ||
      'cp' ||
      'ville' => value.isEmpty ? 'Champ requis' : null,
      'siren' => pattern(_siren, 'Le SIREN comporte 9 chiffres.'),
      'siret' => pattern(
        _siret,
        'Le SIRET comporte 14 chiffres.',
        optional: true,
      ),
      'tva' => pattern(_vat, 'Format attendu : FR40812345678.', optional: true),
      'cap' || 'gam' => amount(),
      'iban' =>
        compactIban(value).isEmpty || _iban.hasMatch(compactIban(value))
            ? null
            : 'IBAN invalide.',
      'bic' => pattern(
        _bic,
        'BIC invalide : 8 ou 11 caractères.',
        optional: true,
      ),
      _ => null,
    };
  }

  /// Valeurs initiales de tous les champs, d'après l'identité légale et les
  /// coordonnées bancaires enregistrées.
  static Map<String, String> initial(
    LegalIdentity? identity,
    GeneralSettings settings,
    Organization organization,
  ) {
    String money(int? amount) => amount == null
        ? ''
        : MinorUnits.edit(amount, currency: organization.currency);
    return {
      'name': identity?.legalName ?? '',
      'form': identity?.legalForm ?? '',
      'siren': identity?.siren ?? '',
      'siret': identity?.siret ?? '',
      'tva': identity?.vatNumber ?? '',
      'cap': money(identity?.shareCapital),
      'rcs': identity?.registryCity ?? '',
      'adr': identity?.address.line1 ?? '',
      'cp': identity?.address.postalCode ?? '',
      'ville': identity?.address.city ?? '',
      'card': identity?.professionalCardNumber ?? '',
      'cci': identity?.professionalCardIssuer ?? '',
      'gar': identity?.guaranteeProvider ?? '',
      'gam': money(identity?.guaranteeAmount),
      'ti': settings.bankHolder ?? '',
      'iban': groupedIban(settings.iban),
      'bic': settings.bic ?? '',
    };
  }

  /// L'identité légale à envoyer, bâtie sur l'existante : coordonnées, régime
  /// de TVA et délai de règlement restent ceux du serveur.
  static LegalIdentity identity(
    Map<String, String> v,
    LegalIdentity? existing,
    Organization organization,
  ) {
    int? amountOf(String key) {
      final text = clean(v[key] ?? '');
      return text == null
          ? null
          : MinorUnits.parse(text, currency: organization.currency);
    }

    return LegalIdentity(
      legalName: (v['name'] ?? '').trim(),
      address: LegalAddress(
        line1: (v['adr'] ?? '').trim(),
        line2: existing?.address.line2,
        postalCode: (v['cp'] ?? '').trim(),
        city: (v['ville'] ?? '').trim(),
        country: existing?.address.country ?? organization.country,
      ),
      phone: existing?.phone,
      contactEmail: existing?.contactEmail,
      siren: (v['siren'] ?? '').trim(),
      siret: clean(v['siret'] ?? ''),
      vatNumber: clean(v['tva'] ?? ''),
      legalForm: clean(v['form'] ?? ''),
      shareCapital: amountOf('cap'),
      registryCity: clean(v['rcs'] ?? ''),
      professionalCardNumber: clean(v['card'] ?? ''),
      professionalCardIssuer: clean(v['cci'] ?? ''),
      guaranteeProvider: clean(v['gar'] ?? ''),
      guaranteeAmount: amountOf('gam'),
      vatRegime: existing?.vatRegime ?? VatRegime.normal,
      vatOnDebits: existing?.vatOnDebits ?? false,
      paymentTermsDays: existing?.paymentTermsDays,
    );
  }
}
