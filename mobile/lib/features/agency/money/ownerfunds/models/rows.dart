import 'fee_statement.dart';
import 'payout_evaluation.dart';
import 'payout_hold.dart';
import 'payout_request.dart';

class const PayoutLine(final PayoutEvaluation account, final String name) {}

class const HoldRow(final PayoutHold hold, final String name) {}

class const FeeRow(final FeeStatement fee, final String name) {}

class const RequestRow(final PayoutAccountRequest request, final String name) {}

/// Ressource ouverte depuis une liste, avec le nom du mandant déjà résolu.
class const NamedArgs<T extends Object>(final T item, final String name) {
  @override
  bool operator ==(Object other) =>
      other is NamedArgs<T> && other.item == item && other.name == name;

  @override
  int get hashCode => Object.hash(item, name);
}
