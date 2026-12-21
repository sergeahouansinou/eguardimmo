import '../../../../core/utils/formatters.dart';
import '../models/unit.dart';

String floorLabel(int floor) => switch (floor) {
  0 => 'Rez-de-chaussée',
  1 => '1er étage',
  > 1 => '${floor}e étage',
  _ => 'Niveau $floor',
};

String unitSubtitle(UnitSummary unit) => [
  unit.type.label,
  if (unit.floor case final floor?) floorLabel(floor),
  if (unit.surfaceHundredths case final surface?) Formatters.surface(surface),
].join(' · ');
