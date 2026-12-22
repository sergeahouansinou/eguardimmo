import '../../../../core/utils/formatters.dart';
import 'supplier_contract.dart';

/// Saisie d'un contrat : le serveur fixe le statut, la référence et la
/// devise. Le PATCH remplace tout, `lockVersion` protège d'une édition
/// concurrente.
class const ContractInput({
  required final String title,
  required final int amountMinor,
  required final ContractFrequency frequency,
  required final DateTime startsOn,
  final String description = '',
  final String? propertyId,
  final DateTime? endsOn,
  final bool autoRenew = false,
  final int? renewalNoticeDays,
  final String contactName = '',
}) {
  Map<String, Object?> toBody({int? lockVersion}) => {
    'title': title.trim(),
    'description': description.trim().isEmpty ? null : description.trim(),
    'property_id': propertyId,
    'amount_minor': amountMinor,
    'frequency': frequency.key,
    'starts_on': Formatters.isoDate(startsOn),
    'ends_on': endsOn == null ? null : Formatters.isoDate(endsOn!),
    'auto_renew': autoRenew,
    'renewal_notice_days': autoRenew ? renewalNoticeDays : null,
    'contact_name': contactName.trim().isEmpty ? null : contactName.trim(),
    'lock_version': ?lockVersion,
  };

  String get fingerprint => toBody().toString();
}
