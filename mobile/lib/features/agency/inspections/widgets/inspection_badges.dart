import 'package:flutter/widgets.dart';

import '../../shared/planche/planche.dart';
import '../models/inspection.dart';
import '../models/inspection_element.dart';

extension InspectionStatusTone on InspectionStatus {
  PlancheTone get tone => switch (this) {
    InspectionStatus.inProgress => PlancheTone.warning,
    InspectionStatus.recorded => PlancheTone.info,
    InspectionStatus.published => PlancheTone.ok,
  };
}

extension InspectionKindTone on InspectionKind {
  PlancheTone get tone => switch (this) {
    InspectionKind.entry => PlancheTone.ok,
    InspectionKind.exit => PlancheTone.info,
  };
}

extension ElementConditionTone on ElementCondition {
  PlancheTone get tone => switch (this) {
    ElementCondition.ok => PlancheTone.ok,
    ElementCondition.fresh => PlancheTone.info,
    ElementCondition.damaged => PlancheTone.warning,
    ElementCondition.missing || ElementCondition.broken => PlancheTone.danger,
  };
}

PlancheBadge inspectionKindBadge(InspectionKind kind) =>
    PlancheBadge(label: kind.label, tone: kind.tone);

PlancheBadge inspectionStatusBadge(InspectionStatus status) =>
    PlancheBadge(label: status.label, tone: status.tone);

PlancheBadge? conformityBadge(bool? matches) => switch (matches) {
  true => const PlancheBadge(label: 'Conforme', tone: PlancheTone.ok),
  false => const PlancheBadge(label: 'Écarts', tone: PlancheTone.danger),
  null => null,
};

extension ElementConditionIcon on ElementCondition {
  IconData get icon => switch (this) {
    ElementCondition.ok => PlancheIcons.checkCircle,
    ElementCondition.fresh => PlancheIcons.sparkles,
    ElementCondition.damaged => PlancheIcons.warning,
    ElementCondition.missing => PlancheIcons.questionCircle,
    ElementCondition.broken => PlancheIcons.multiplyCircle,
  };

  PlancheTone get iconTone => switch (this) {
    ElementCondition.ok || ElementCondition.fresh => PlancheTone.ok,
    ElementCondition.damaged => PlancheTone.warning,
    ElementCondition.missing || ElementCondition.broken => PlancheTone.danger,
  };
}
