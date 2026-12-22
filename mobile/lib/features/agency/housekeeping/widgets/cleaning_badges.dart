import '../../shared/planche/planche.dart';
import '../models/housekeeping_enums.dart';

PlancheBadge cleaningStatusBadge(
  CleaningStatus status, {
  bool entretiens = false,
}) => PlancheBadge(
  label: status.label,
  tone: entretiens && status == CleaningStatus.cancelled
      ? PlancheTone.neutral
      : status.tone,
);

PlancheBadge cleaningTypeBadge(CleaningType type, {bool entretiens = false}) {
  if (!entretiens) return PlancheBadge(label: type.label, color: type.color);
  final tone = type.entretiensTone;
  return PlancheBadge(
    label: type.label,
    tone: tone,
    color: tone == PlancheTone.neutral ? PlancheColors.text : null,
  );
}

PlancheBadge cleaningPriorityBadge(
  CleaningPriority priority, {
  bool entretiens = false,
}) => entretiens
    ? PlancheBadge(label: priority.label, tone: priority.entretiensTone)
    : PlancheBadge(label: priority.label, color: priority.color);
