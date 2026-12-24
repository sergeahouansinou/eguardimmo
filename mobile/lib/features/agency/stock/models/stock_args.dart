import '../../../../core/routes/route_args.dart';
import 'movement_kind.dart';

class const StockItemFormArgs({final String? itemId}) {
  bool get isValid => itemId == null || ResourceArgs(itemId!).isValid;
}

class const StockMovementArgs({
  final String? itemId,
  final MovementKind? kind,
}) {
  bool get isValid => itemId == null || ResourceArgs(itemId!).isValid;
}
