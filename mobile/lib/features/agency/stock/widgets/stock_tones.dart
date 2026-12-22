import 'dart:ui';

import '../../ui/ag_style.dart';
import '../models/movement_kind.dart';
import '../models/stock_item.dart';

extension MovementKindTones on MovementKind {
  Color get bar => switch (this) {
    MovementKind.exit || MovementKind.loss => AgColors.error,
    MovementKind.adjust => AgColors.warning,
    _ => AgColors.accent,
  };

  Color get badge => switch (this) {
    MovementKind.exit || MovementKind.loss => AgColors.error,
    MovementKind.adjust => AgColors.warningDark,
    MovementKind.transfer => AgColors.accentDark,
    MovementKind.entry || MovementKind.returned => AgColors.successDark,
  };
}

extension StockLevelTones on StockLevel {
  Color get bar => switch (this) {
    StockLevel.inactive => AgColors.disabled,
    StockLevel.critical => AgColors.error,
    StockLevel.medium => AgColors.warning,
    StockLevel.healthy => AgColors.accent,
  };

  Color get text => switch (this) {
    StockLevel.inactive => AgColors.muted,
    StockLevel.critical => AgColors.error,
    StockLevel.medium => AgColors.warningDark,
    StockLevel.healthy => AgColors.accentDark,
  };
}

String signedQuantity(int quantity) => switch (quantity) {
  > 0 => '+$quantity',
  < 0 => '−${-quantity}',
  _ => '0',
};

Color quantityColor(int quantity) =>
    quantity < 0 ? AgColors.error : AgColors.accentDark;
