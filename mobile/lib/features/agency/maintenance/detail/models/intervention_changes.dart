import '../../../../../core/utils/formatters.dart';
import '../../../models/agency_intervention.dart';
import '../../../models/intervention_detail.dart';

/// Écarts entre la fiche lue et la saisie : le PATCH ne porte que les champs
/// modifiés, la `lock_version` étant ajoutée par le service.
class const InterventionChanges._({
  required final Map<String, Object?> fields,
  required final List<String> lines,
  final String? invalid,
}) {
  factory InterventionChanges.between(
    InterventionDetail detail, {
    required String title,
    required String description,
    required String room,
    required String availability,
    required InterventionPriority priority,
    required Responsibility responsibility,
    required DateTime? dueOn,
    required int? estimatedAmount,
  }) {
    final fields = <String, Object?>{};
    final lines = <String>[];
    final cleanTitle = title.trim();
    final cleanDescription = description.trim();
    if (cleanTitle.length < 3) {
      return const InterventionChanges._(
        fields: {},
        lines: [],
        invalid: 'Le titre doit compter 3 caractères au moins.',
      );
    }
    if (cleanDescription.length < 3) {
      return const InterventionChanges._(
        fields: {},
        lines: [],
        invalid: 'La description doit compter 3 caractères au moins.',
      );
    }
    void text(String key, String label, String next, String? current) {
      if (next != (current ?? '')) {
        fields[key] = next.isEmpty ? null : next;
        lines.add(next.isEmpty ? '$label effacé' : '$label : $next');
      }
    }

    text('title', 'Titre', cleanTitle, detail.summary.title);
    text('description', 'Description', cleanDescription, detail.description);
    text('room', 'Pièce', room.trim(), detail.room);
    text(
      'availability',
      'Disponibilités',
      availability.trim(),
      detail.availability,
    );
    if (priority != detail.priority) {
      fields['priority'] = priority.name;
      lines.add('Priorité : ${priority.label}');
    }
    if (responsibility != detail.responsibility) {
      fields['responsibility'] = responsibility.key;
      lines.add('Responsabilité : ${responsibility.label}');
    }
    if (dueOn != detail.dueOn && dueOn != null) {
      fields['due_on'] = Formatters.isoDate(dueOn);
      lines.add('Échéance : ${Formatters.dateLong(dueOn)}');
    }
    final current = detail.summary.estimatedAmount?.minor;
    if (estimatedAmount != null && estimatedAmount != current) {
      fields['estimated_amount'] = estimatedAmount;
      lines.add(
        'Estimation : ${Formatters.money(estimatedAmount, currency: detail.currency)}',
      );
    }
    return InterventionChanges._(fields: fields, lines: lines);
  }

  bool get isEmpty => fields.isEmpty;

  String get summary => lines.join('\n');
}
