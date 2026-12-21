import '../../../../../core/utils/json_reader.dart';

/// Profil de lecture d'un relevé CSV, tel que le serveur le stocke et le valide.
class const CsvProfile({
  required final String delimiter,
  required final String dateFormat,
  required final String decimalSeparator,
  required final Map<String, String> columns,
  final String? encoding,
  final bool hasHeader = true,
  final String thousandsSeparator = '',
}) {
  static const delimiters = {
    ';': 'Point-virgule',
    ',': 'Virgule',
    '\t': 'Tabulation',
  };
  static const dateFormats = ['d/m/Y', 'Y-m-d', 'd-m-Y', 'd.m.Y'];
  static const encodings = ['UTF-8', 'Windows-1252'];
  static const requiredColumns = {
    'booking_date': 'Date d’opération',
    'label': 'Libellé',
  };
  static const amountColumns = {
    'amount': 'Montant signé',
    'credit': 'Crédit',
    'debit': 'Débit',
  };
  static const optionalColumns = {
    'value_date': 'Date de valeur',
    'bank_reference': 'Référence bancaire',
    'end_to_end_id': 'Identifiant de bout en bout',
    'remittance_reference': 'Référence de remise',
    'counterparty_name': 'Nom du tiers',
    'counterparty_iban': 'IBAN du tiers',
    'transaction_code': 'Code opération',
  };

  factory CsvProfile.fromJson(Map<String, Object?> json) {
    final columns = <String, String>{};
    for (final entry in Json.child(json, 'columns').entries) {
      final value = entry.value;
      if (value is int || value is String) columns[entry.key] = '$value';
    }
    return CsvProfile(
      delimiter: Json.string(json, 'delimiter'),
      encoding: Json.stringOrNull(json, 'encoding'),
      hasHeader: json['has_header'] is bool
          ? json['has_header']! as bool
          : true,
      dateFormat: Json.string(json, 'date_format'),
      decimalSeparator: Json.string(json, 'decimal_separator'),
      thousandsSeparator: Json.stringOrNull(json, 'thousands_separator') ?? '',
      columns: columns,
    );
  }

  static Object columnValue(String text) {
    final trimmed = text.trim();
    return RegExp(r'^\d{1,3}$').hasMatch(trimmed)
        ? int.parse(trimmed)
        : trimmed;
  }

  Map<String, Object?> toJson() => {
    'delimiter': delimiter,
    'encoding': ?encoding,
    'has_header': hasHeader,
    'date_format': dateFormat,
    'decimal_separator': decimalSeparator,
    'thousands_separator': thousandsSeparator,
    'columns': {
      for (final entry in columns.entries)
        if (entry.value.trim().isNotEmpty) entry.key: columnValue(entry.value),
    },
  };
}
