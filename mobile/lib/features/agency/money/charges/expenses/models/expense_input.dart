import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../../../core/utils/formatters.dart';
import '../../../../../../core/utils/image_header.dart';
import '../../common/models/charges_enums.dart';

/// Justificatif photo prêt à l'envoi : le format vient des octets, jamais
/// du nom de fichier.
class const ExpenseDocument(final Uint8List bytes, final ImageFormat format) {
  static ExpenseDocument? tryOf(Uint8List bytes) {
    final header = ImageHeaders.parse(bytes);
    return header == null ? null : ExpenseDocument(bytes, header.format);
  }

  String get fileName => 'justificatif.${format.name}';

  MultipartFile toMultipart() => MultipartFile.fromBytes(
    bytes,
    filename: fileName,
    contentType: DioMediaType.parse(format.mimeType),
  );
}

/// Saisie d'une dépense. Montants en unités mineures, jamais de décimal ;
/// la devise est celle de l'organisation, le serveur la refuse dans la demande.
class const ExpenseInput({
  required final String propertyId,
  required final ExpenseKind kind,
  required final String categoryTermId,
  required final DateTime documentOn,
  required final DateTime serviceFrom,
  required final DateTime serviceToInclusive,
  required final int totalGross,
  required final ExpenseSettlement settlement,
  final String? unitId,
  final String? payeeLabel,
  final String? reference,
  final int taxAmount = 0,
  final int recoverableAmount = 0,
  final String? recoverableRubric,
  final DateTime? paidOn,
  final ExpenseDocument? document,
}) {
  Map<String, Object?> toFields() => {
    'property_id': propertyId,
    'unit_id': ?unitId,
    'kind': kind.key,
    'category_term_id': categoryTermId,
    if (payeeLabel != null && payeeLabel!.isNotEmpty) 'payee_label': payeeLabel,
    if (reference != null && reference!.isNotEmpty) 'reference': reference,
    'document_on': Formatters.isoDate(documentOn),
    'service_from': Formatters.isoDate(serviceFrom),
    'service_to': Formatters.isoDate(
      serviceToInclusive.add(const Duration(days: 1)),
    ),
    'total_gross': totalGross,
    if (taxAmount > 0) 'tax_amount': taxAmount,
    if (recoverableAmount > 0) 'recoverable_amount': recoverableAmount,
    if (recoverableAmount > 0) 'recoverable_rubric': ?recoverableRubric,
    'settlement': settlement.key,
    if (paidOn != null) 'paid_on': Formatters.isoDate(paidOn!),
  };

  /// Sans justificatif la demande est un JSON ; avec, un envoi multipart où
  /// les entiers voyagent en texte, que le serveur relit comme entiers.
  Object toBody() {
    final fields = toFields();
    final file = document;
    if (file == null) return fields;
    return FormData.fromMap({
      for (final MapEntry(:key, :value) in fields.entries) key: '$value',
      'document': file.toMultipart(),
    });
  }

  String get fingerprint => [
    ...toFields().entries.map((e) => '${e.key}=${e.value}'),
    if (document case final file?) 'doc=${Object.hashAll(file.bytes)}',
  ].join('|');
}
