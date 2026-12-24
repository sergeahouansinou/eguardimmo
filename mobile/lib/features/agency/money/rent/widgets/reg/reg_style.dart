import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_palette.dart';

abstract final class RentIcons() {
  static const family = 'AuthIcons';
  static const search = IconData(0xf4a5, fontFamily: family);
  static const filter = IconData(0xf7dc, fontFamily: family);
  static const chevronDown = IconData(0xf5d5, fontFamily: family);
  static const check = IconData(0xf3fd, fontFamily: family);
  static const checkCircle = IconData(0xf3fe, fontFamily: family);
  static const checkRound = IconData(0xf3ff, fontFamily: family);
  static const circle = IconData(0xf401, fontFamily: family);
  static const alert = IconData(0xf661, fontFamily: family);
  static const alertDialog = IconData(0xf660, fontFamily: family);
  static const addPayment = IconData(0xf8ea, fontFamily: family);
  static const eye = IconData(0xf424, fontFamily: family);
  static const download = IconData(0xf4ed, fontFamily: family);
  static const more = IconData(0xf8da, fontFamily: family);
  static const person = IconData(0xf7bf, fontFamily: family);
  static const generate = IconData(0xf4e3, fontFamily: family);
  static const stop = IconData(0xf828, fontFamily: family);
  static const emptyDocs = IconData(0xf639, fontFamily: family);
  static const payments = IconData(0xf4f5, fontFamily: family);
  static const remind = IconData(0xf3e1, fontFamily: family);
  static const cancel = IconData(0xf405, fontFamily: family);
  static const close = IconData(0xf404, fontFamily: family);
  static const issue = IconData(0xf636, fontFamily: family);
  static const forward = IconData(0xf3d3, fontFamily: family);
  static const info = IconData(0xf44c, fontFamily: family);
  static const zoomIn = IconData(0xf8ac, fontFamily: family);
  static const zoomOut = IconData(0xf8ad, fontFamily: family);
  static const reference = IconData(0xf728, fontFamily: family);
  static const calendar = IconData(0xf4be, fontFamily: family);
  static const cancelPayment = IconData(0xf545, fontFamily: family);
  static const emptyPayments = IconData(0xf8eb, fontFamily: family);
  static const reset = IconData(0xf49a, fontFamily: family);
  static const addDetails = IconData(0xf48a, fontFamily: family);
  static const sortDesc = Icons.south_rounded;
  static const sortAsc = Icons.north_rounded;
  static const unit = IconData(0xf8b5, fontFamily: family);
}

enum RegTone() {
  success,
  warning,
  danger,
  info,
  neutral;

  Color color(AppPalette p) => switch (this) {
    success => p.onSuccessSoft,
    warning => p.text,
    danger => p.onDangerSoft,
    info => p.onPrimarySoft,
    neutral => p.textSubtle,
  };
}

abstract final class RegText() {
  static const _tabular = [FontFeature.tabularFigures()];

  static TextStyle _base(BuildContext context) =>
      Theme.of(context).textTheme.bodyMedium!;

  static TextStyle strong(BuildContext context, {Color? color}) =>
      _base(context).copyWith(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w600,
        color: color ?? context.palette.text,
        fontFeatures: _tabular,
      );

  static TextStyle secondary(BuildContext context, {Color? color}) =>
      _base(context).copyWith(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w400,
        color: color ?? context.palette.textSubtle,
      );

  static TextStyle tertiary(BuildContext context, {Color? color}) =>
      _base(context).copyWith(
        fontSize: 11,
        height: 14 / 11,
        fontWeight: FontWeight.w400,
        color: color ?? context.palette.textSubtle,
      );

  static TextStyle amount(
    BuildContext context, {
    Color? color,
    double size = 15,
  }) => _base(context).copyWith(
    fontSize: size,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
    color: color ?? context.palette.text,
    fontFeatures: _tabular,
  );

  static TextStyle section(BuildContext context) => _base(context).copyWith(
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w600,
    color: context.palette.text,
  );

  static TextStyle badge(BuildContext context, RegTone tone) =>
      _base(context).copyWith(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w600,
        color: tone.color(context.palette),
      );

  static TextStyle label(BuildContext context) => _base(context).copyWith(
    fontSize: 13,
    height: 17 / 13,
    fontWeight: FontWeight.w500,
    color: context.palette.textMuted,
  );

  static TextStyle error(BuildContext context) => _base(context).copyWith(
    fontSize: 12,
    height: 16 / 12,
    color: context.palette.onDangerSoft,
  );
}
