import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';

class const LeaseTerms({
  required final int? dueDay,
  required final String billingTiming,
  required final Money? rent,
  required final Money? charges,
}) {
  static const _rentKeys = {'rent', 'rent_supplement'};
  static const _chargeKeys = {'charges_provision', 'charges_flat'};

  factory LeaseTerms.fromJson(Map<String, Object?> json) {
    final currency = Json.string(json, 'currency');
    var rent = 0;
    var charges = 0;
    var hasRent = false;
    var hasCharges = false;
    for (final entry in Json.list(json['terms'], 'termes')) {
      final term = Json.object(entry, 'terme');
      if (!Json.boolean(term, 'in_force')) continue;
      final key = Json.stringOrNull(
        Json.child(term, 'component'),
        'semantic_key',
      );
      final amount = Money.fromJson(term, 'amount').minor;
      if (_rentKeys.contains(key)) {
        rent += amount;
        hasRent = true;
      } else if (_chargeKeys.contains(key)) {
        charges += amount;
        hasCharges = true;
      }
    }
    return LeaseTerms(
      dueDay: Json.integerOrNull(json, 'due_day'),
      billingTiming: Json.string(json, 'billing_timing'),
      rent: hasRent ? Money(rent, currency) : null,
      charges: hasCharges ? Money(charges, currency) : null,
    );
  }

  String get timingLabel =>
      billingTiming == 'arrears' ? 'à terme échu' : 'à échoir';

  Money? get total => rent == null && charges == null
      ? null
      : Money(
          (rent?.minor ?? 0) + (charges?.minor ?? 0),
          (rent ?? charges)!.currency,
        );
}
