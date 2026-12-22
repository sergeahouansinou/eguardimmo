import '../../../../core/utils/json_reader.dart';

class const RegimeDefaults({
  required final int durationMonths,
  required final int minimumDurationMonths,
  required final bool tacitRenewal,
  final int? maximumDurationMonths,
  final int? renewalMonths,
  final int? depositCapMonths,
  final int? tenantNoticeMonths,
  final int? landlordNoticeMonths,
}) {
  factory RegimeDefaults.fromJson(Map<String, Object?> json) => RegimeDefaults(
    durationMonths: Json.integer(json, 'duration_months'),
    minimumDurationMonths: Json.integer(json, 'minimum_duration_months'),
    maximumDurationMonths: Json.integerOrNull(json, 'maximum_duration_months'),
    tacitRenewal: Json.boolean(json, 'tacit_renewal'),
    renewalMonths: Json.integerOrNull(json, 'renewal_months'),
    depositCapMonths: Json.integerOrNull(json, 'deposit_cap_months'),
    tenantNoticeMonths: Json.integerOrNull(json, 'tenant_notice_months'),
    landlordNoticeMonths: Json.integerOrNull(json, 'landlord_notice_months'),
  );
}

enum JurisdictionFieldType(final String key) {
  boolean('boolean'),
  choice('enum'),
  integer('integer'),
  text('string');

  static JurisdictionFieldType parse(String text) {
    for (final type in values) {
      if (type.key == text) return type;
    }
    throw FormatException('Type de champ de juridiction inconnu : $text');
  }
}

class const JurisdictionField({
  required final String key,
  required final JurisdictionFieldType type,
  required final List<String> options,
}) {
  static const labels = {
    'revision_index': 'Indice de révision',
    'irl_reference_quarter': 'Trimestre de référence de l’IRL',
    'tense_zone': 'Zone tendue',
    'rent_control': 'Encadrement des loyers',
    'energy_class': 'Classe énergétique du logement',
    'landlord_is_legal_entity': 'Bailleur personne morale',
    'advance_rent_over_two_months': 'Loyer payé d’avance sur plus de 2 mois',
    'tenant_notice_reason': 'Motif de préavis réduit du locataire',
    'student': 'Locataire étudiant',
    'deposit_return_months': 'Délai de restitution du dépôt (mois)',
  };

  factory JurisdictionField.fromJson(Map<String, Object?> json) =>
      JurisdictionField(
        key: Json.string(json, 'key'),
        type: JurisdictionFieldType.parse(Json.string(json, 'type')),
        options: Json.strings(json, 'options'),
      );

  String get label => labels[key] ?? key;

  String get placeholder => switch (key) {
    'irl_reference_quarter' => '2025-T4',
    'deposit_return_months' => '1 ou 2',
    _ => '',
  };

  String optionLabel(String option) {
    if (key == 'tenant_notice_reason') {
      return _noticeLabels[option] ?? option;
    }
    return option == 'irl' ? 'IRL' : option;
  }

  static const _noticeLabels = {
    'first_employment': 'Premier emploi',
    'transfer': 'Mutation professionnelle',
    'job_loss': 'Perte d’emploi',
    'new_job_after_loss': 'Nouvel emploi après une perte d’emploi',
    'health': 'Raison de santé',
    'minimum_income': 'Bénéficiaire du RSA ou de minima sociaux',
    'social_housing': 'Attribution d’un logement social',
  };
}

class const Regime({
  required final String key,
  required final String label,
  required final String jurisdiction,
  required final String currency,
  required final RegimeDefaults defaults,
  required final List<JurisdictionField> fields,
}) {
  factory Regime.fromJson(Map<String, Object?> json) => Regime(
    key: Json.string(json, 'key'),
    label: Json.string(json, 'label'),
    jurisdiction: Json.string(json, 'jurisdiction'),
    currency: Json.string(json, 'currency'),
    defaults: RegimeDefaults.fromJson(Json.child(json, 'defaults')),
    fields: [
      for (final field in Json.list(
        json['jurisdiction_data_fields'],
        'jurisdiction_data_fields',
      ))
        JurisdictionField.fromJson(Json.object(field, 'champ')),
    ],
  );
}

class const TermOption({
  required final String id,
  required final String key,
  required final String label,
  final String? semanticKey,
}) {
  factory TermOption.fromJson(Map<String, Object?> json) {
    final labels = Json.child(json, 'labels');
    final fr = labels['fr'];
    return TermOption(
      id: Json.string(json, 'id'),
      key: Json.string(json, 'key'),
      label: fr is String ? fr : Json.string(json, 'key'),
      semanticKey: Json.stringOrNull(json, 'semantic_key'),
    );
  }

  bool get isDeposit => semanticKey == 'deposit';
  bool get isRent => semanticKey == 'rent';
  bool get isCharges => semanticKey == 'charges';
}

enum CustomFieldType(final String key) {
  text('text'),
  number('number'),
  money('money'),
  date('date'),
  boolean('bool'),
  select('select'),
  multiselect('multiselect'),
  term('term'),
  url('url');

  static CustomFieldType parse(String text) {
    for (final type in values) {
      if (type.key == text) return type;
    }
    throw FormatException('Type de champ personnalisé inconnu : $text');
  }
}

class const CustomFieldOption({
  required final String key,
  required final String label,
}) {}

class const CustomField({
  required final String key,
  required final String label,
  required final CustomFieldType type,
  required final List<CustomFieldOption> options,
  required final bool required,
  final String? vocabulary,
}) {
  factory CustomField.fromJson(Map<String, Object?> json) {
    final labels = Json.child(json, 'labels');
    final fr = labels['fr'];
    return CustomField(
      key: Json.string(json, 'key'),
      label: fr is String ? fr : Json.string(json, 'key'),
      type: CustomFieldType.parse(Json.string(json, 'type')),
      vocabulary: Json.stringOrNull(json, 'vocabulary'),
      required: Json.boolean(json, 'required'),
      options: [
        for (final option
            in json['options'] == null
                ? const <Object?>[]
                : Json.list(json['options'], 'options'))
          CustomFieldOption(
            key: Json.string(Json.object(option, 'option'), 'key'),
            label: _optionLabel(Json.object(option, 'option')),
          ),
      ],
    );
  }

  static String _optionLabel(Map<String, Object?> option) {
    final fr = Json.child(option, 'labels')['fr'];
    return fr is String ? fr : Json.string(option, 'key');
  }
}
