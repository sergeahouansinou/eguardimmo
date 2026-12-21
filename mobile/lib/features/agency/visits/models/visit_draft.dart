import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/path_ids.dart';

class const VisitDraft({
  required final String prospectName,
  required final DateTime day,
  final String? prospectPhone,
  final String? prospectEmail,
  final String? time,
  final int? durationMinutes,
  final int? reminderMinutes,
  final String? propertyId,
  final String? unitId,
  final String? placeLabel,
  final String notes = '',
}) {
  static const titleMax = 120;
  static const notesMax = 1000;
  static const nameMax = 120;
  static const phoneMax = 30;
  static const emailMax = 254;
  static const _prefix = 'Visite';
  static const _separator = ' — ';

  String get title {
    final suffix = placeLabel == null ? '' : '$_separator$placeLabel';
    const head = '$_prefix$_separator';
    final room = titleMax - head.length - suffix.length;
    if (prospectName.isEmpty) {
      return placeLabel == null ? _prefix : _fit('$head$placeLabel');
    }
    if (room < 1) return _fit('$head$prospectName');
    final name = prospectName.length <= room
        ? prospectName
        : '${prospectName.substring(0, room - 1)}…';
    return '$head$name$suffix';
  }

  Map<String, Object?> toJson({int? lockVersion, bool creation = false}) => {
    if (creation) 'kind': 'visit',
    'lock_version': ?lockVersion,
    'title': title,
    'notes': notes.trim().isEmpty ? null : notes.trim(),
    'starts_on': Formatters.isoDate(day),
    'start_time': time,
    'duration_minutes': time == null ? null : durationMinutes,
    'reminder_offset_minutes': reminderMinutes,
    'property_id': propertyId == null ? null : PathIds.uuid(propertyId!),
    'unit_id': unitId == null ? null : PathIds.uuid(unitId!),
    'prospect_name': prospectName,
    'prospect_phone': prospectPhone,
    'prospect_email': prospectEmail,
  };

  static String _fit(String text) =>
      text.length <= titleMax ? text : '${text.substring(0, titleMax - 1)}…';
}

abstract final class VisitRules() {
  static final RegExp _email = RegExp(r'^[^@\s<>]+@[^@\s<>]+\.[^@\s<>]+$');

  static Map<String, String> check({
    required String name,
    required String phone,
    required String email,
    required String notes,
    required DateTime? day,
  }) {
    final errors = <String, String>{};
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      errors['prospect_name'] = 'Indiquez le nom du prospect.';
    } else if (trimmedName.length > VisitDraft.nameMax) {
      errors['prospect_name'] = '120 caractères au plus.';
    } else if (_hasBrackets(trimmedName)) {
      errors['prospect_name'] = _bracketsText;
    }
    if (phone.trim().length > VisitDraft.phoneMax) {
      errors['prospect_phone'] = '30 caractères au plus.';
    }
    final trimmedEmail = email.trim();
    if (trimmedEmail.isNotEmpty &&
        (trimmedEmail.length > VisitDraft.emailMax ||
            !_email.hasMatch(trimmedEmail))) {
      errors['prospect_email'] = 'Adresse e-mail invalide.';
    }
    if (day == null) errors['starts_on'] = 'Choisissez la date de la visite.';
    if (notes.trim().length > VisitDraft.notesMax) {
      errors['notes'] = '1 000 caractères au plus.';
    } else if (_hasBrackets(notes)) {
      errors['notes'] = _bracketsText;
    }
    return errors;
  }

  static const _bracketsText = 'Les signes < et > ne sont pas acceptés.';

  static bool _hasBrackets(String text) =>
      text.contains('<') || text.contains('>');
}
