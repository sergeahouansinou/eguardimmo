import 'recovery_enums.dart';

enum CasePhase(final String label, final ActType? act) {
  amicable('Amiable', null),
  reminder('Relance', ActType.reminder),
  formalNotice('Mise en demeure', ActType.formalNotice),
  litigation('Contentieux', ActType.bailiffAction);

  static CasePhase of(Iterable<ActType> types) {
    final set = types.toSet();
    return set.contains(ActType.bailiffAction)
        ? litigation
        : set.contains(ActType.formalNotice)
        ? formalNotice
        : set.contains(ActType.reminder)
        ? reminder
        : amicable;
  }

  List<CasePhase> get escalations => values.sublist(index + 1);

  String get escalationLabel => switch (this) {
    litigation => 'Contentieux (commissaire de justice)',
    _ => label,
  };
}
