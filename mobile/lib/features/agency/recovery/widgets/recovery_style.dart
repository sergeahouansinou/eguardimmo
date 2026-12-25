import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/formatters.dart';
import '../models/case_phase.dart';
import '../models/recovery_enums.dart';

enum BadgeTone() {
  ok,
  info,
  warn,
  danger,
  mute;

  Color color(AppPalette p) => switch (this) {
    ok => p.onSuccessSoft,
    info => p.onPrimarySoft,
    warn => p.onWarningSoft,
    danger => p.onDangerSoft,
    mute => p.textSubtle,
  };
}

BadgeTone phaseTone(CasePhase phase) => switch (phase) {
  CasePhase.amicable => BadgeTone.ok,
  CasePhase.reminder => BadgeTone.info,
  CasePhase.formalNotice => BadgeTone.warn,
  CasePhase.litigation => BadgeTone.danger,
};

({String label, BadgeTone tone})? listStatusBadge(CaseStatus status) =>
    switch (status) {
      CaseStatus.open => null,
      CaseStatus.inPlan => (label: 'En plan', tone: BadgeTone.info),
      CaseStatus.closed => (label: 'Clôturé', tone: BadgeTone.mute),
      CaseStatus.uncollectible => (
        label: 'Irrécouvrable',
        tone: BadgeTone.danger,
      ),
    };

({String label, BadgeTone tone})? detailStatusBadge(CaseStatus status) =>
    switch (status) {
      CaseStatus.open => null,
      CaseStatus.inPlan => (label: 'Plan d’apurement', tone: BadgeTone.info),
      CaseStatus.closed => (label: 'Clôturé', tone: BadgeTone.mute),
      CaseStatus.uncollectible => (
        label: 'Irrécouvrable',
        tone: BadgeTone.danger,
      ),
    };

String actLabel(ActType type) => switch (type) {
  ActType.email => 'Courriel',
  ActType.bailiffAction => 'Acte de commissaire de justice',
  ActType.transmission => 'Transmission',
  ActType.revocation => 'Révocation',
  _ => type.label,
};

String recoveryDay(DateTime day) =>
    DateFormat('dd MMM yyyy', Formatters.locale).format(day);

String plural(int count, String one, String many) =>
    '$count ${count > 1 ? many : one}';

abstract final class RecoveryText() {
  static const _figures = [FontFeature.tabularFigures()];

  static TextStyle strong(BuildContext context) =>
      Theme.of(context).textTheme.labelLarge!;

  static TextStyle strongSmall(BuildContext context) =>
      Theme.of(context).textTheme.titleSmall!;

  static TextStyle body(BuildContext context) =>
      Theme.of(context).textTheme.titleSmall!
          .copyWith(fontWeight: FontWeight.w400, height: 18 / 13);

  static TextStyle muted(BuildContext context) =>
      Theme.of(context).textTheme.bodySmall!
          .copyWith(color: context.palette.textSubtle);

  static TextStyle faint(BuildContext context) =>
      Theme.of(context).textTheme.labelSmall!
          .copyWith(color: context.palette.textSubtle);

  static TextStyle figures(TextStyle style) =>
      style.copyWith(fontFeatures: _figures);
}

class const BadgeText({
  super.key,
  required final String label,
  required final BadgeTone tone,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(
    label,
    style: Theme.of(context).textTheme.bodySmall!.copyWith(
      color: tone.color(context.palette),
      fontWeight: FontWeight.w600,
    ),
  );
}
