import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../../../core/utils/formatters.dart';
import '../../../../../../core/utils/image_header.dart';
import '../../common/models/charges_enums.dart';

/// Justificatif prêt à l'envoi, image ou PDF : le format vient des octets,
/// jamais du nom de fichier. Le nom d'origine ne sert qu'à l'affichage.
class const ExpenseDocument(
  final Uint8List bytes,
  final String mimeType,
  final String extension, {
  final String? displayName,
}) {
  static const maxBytes = 10 * 1024 * 1024;
  static const _pdfSignature = [0x25, 0x50, 0x44, 0x46, 0x2D];

  static ExpenseDocument? tryOf(Uint8List bytes, {String? name}) {
    if (bytes.isEmpty || bytes.length > maxBytes) return null;
    final header = ImageHeaders.parse(bytes);
    if (header != null) {
      return ExpenseDocument(
        bytes,
        header.format.mimeType,
        header.format.name,
        displayName: name,
      );
    }
    return _isPdf(bytes)
        ? ExpenseDocument(bytes, 'application/pdf', 'pdf', displayName: name)
        : null;
  }

  static bool _isPdf(Uint8List bytes) {
    if (bytes.length <= _pdfSignature.length) return false;
    for (var i = 0; i < _pdfSignature.length; i++) {
      if (bytes[i] != _pdfSignature[i]) return false;
    }
    return true;
  }

  bool get isPdf => mimeType == 'application/pdf';

  String get fileName => 'justificatif.$extension';

  String get label => displayName ?? fileName;

  MultipartFile toMultipart() => MultipartFile.fromBytes(
    bytes,
    filename: fileName,
    contentType: DioMediaType.parse(mimeType),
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
