import '../../../../core/utils/json_reader.dart';

enum ProvisionMode(final String wire, final String label, final String hint) {
  flat(
    'flat',
    'Forfaitaire',
    'Montant fixe chaque mois, sans régularisation des dépenses réelles.',
  ),
  estimated(
    'estimated',
    'Estimé',
    'Provision mensuelle ajustée aux dépenses réelles lors de la régularisation.',
  );

  static ProvisionMode parse(String wire) {
    for (final mode in values) {
      if (mode.wire == wire) return mode;
    }
    throw FormatException('« provision_mode » : valeur inconnue « $wire »');
  }
}

enum AllocationKey(final String wire, final String label) {
  tantiemes('tantiemes', 'Tantièmes'),
  surface('surface', 'Surface'),
  equal('equal', 'Parts égales'),
  consumption('consumption', 'Consommation');

  static AllocationKey parse(String wire) {
    for (final key in values) {
      if (key.wire == wire) return key;
    }
    throw FormatException('« allocation_key » : valeur inconnue « $wire »');
  }
}

enum BalanceSettlement(
  final String wire,
  final String label,
  final String description,
) {
  nextRents(
    'next_rents',
    'Sur les prochains loyers',
    'Le solde est réparti sur les appels à venir.',
  ),
  spread12(
    'spread_12',
    'Étalé sur 12 mois',
    'Un plan d’échelonnement est enregistré.',
  ),
  separateCall(
    'separate_call',
    'Appel distinct',
    'Une échéance dédiée est émise.',
  ),
  creditNote(
    'credit_note',
    'Avoir',
    'Le trop-perçu est porté au crédit du locataire.',
  ),
  none('none', 'Aucun règlement automatique', 'L’équipe choisit à l’émission.');

  static BalanceSettlement parse(String wire) {
    for (final settlement in values) {
      if (settlement.wire == wire) return settlement;
    }
    throw FormatException('« settlement » : valeur inconnue « $wire »');
  }
}

class const ChargesSettings({
  required final ProvisionMode provisionMode,
  required final bool regularizationEnabled,
  required final int regularizationMonth,
  required final AllocationKey allocationKey,
  required final BalanceSettlement settlement,
}) {
  static const monthNames = [
    'Janvier',
    'Février',
    'Mars',
    'Avril',
    'Mai',
    'Juin',
    'Juillet',
    'Août',
    'Septembre',
    'Octobre',
    'Novembre',
    'Décembre',
  ];

  factory ChargesSettings.fromJson(Map<String, Object?> json) =>
      ChargesSettings(
        provisionMode: ProvisionMode.parse(Json.string(json, 'provision_mode')),
        regularizationEnabled: Json.boolean(json, 'regularization_enabled'),
        regularizationMonth: Json.integer(json, 'regularization_month'),
        allocationKey: AllocationKey.parse(Json.string(json, 'allocation_key')),
        settlement: BalanceSettlement.parse(Json.string(json, 'settlement')),
      );

  Map<String, Object?> toJson() => {
    'provision_mode': provisionMode.wire,
    'regularization_enabled': regularizationEnabled,
    'regularization_month': regularizationMonth,
    'allocation_key': allocationKey.wire,
    'settlement': settlement.wire,
  };
}
