import 'planning_member.dart';

class const DictationResult({
  required final String title,
  final DateTime? dueOn,
  final String? assigneeUserId,
}) {}

/// Lecture d'une phrase dictée au clavier : un titre, une échéance
/// (« demain », « lundi », « le 28/11 », « dans 3 jours ») et un responsable
/// (« pour Samson »). Ce qui n'est pas reconnu reste dans le titre.
abstract final class TaskDictation() {
  static const _days = {
    'lundi': DateTime.monday,
    'mardi': DateTime.tuesday,
    'mercredi': DateTime.wednesday,
    'jeudi': DateTime.thursday,
    'vendredi': DateTime.friday,
    'samedi': DateTime.saturday,
    'dimanche': DateTime.sunday,
  };

  static const _accents = {
    'à': 'a',
    'â': 'a',
    'ä': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'î': 'i',
    'ï': 'i',
    'ô': 'o',
    'ö': 'o',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ç': 'c',
    '’': "'",
  };

  static String _fold(String text) {
    final buffer = StringBuffer();
    for (final rune in text.toLowerCase().runes) {
      final char = String.fromCharCode(rune);
      buffer.write(_accents[char] ?? char);
    }
    return buffer.toString();
  }

  static DictationResult parse(
    String text, {
    required DateTime today,
    required List<PlanningMember> members,
  }) {
    var rest = text.trim();
    DateTime? due;
    String? assignee;

    (DateTime?, String) take(RegExp pattern, DateTime? Function(Match) read) {
      final match = pattern.firstMatch(_fold(rest));
      if (match == null) return (null, rest);
      final value = read(match);
      if (value == null) return (null, rest);
      return (
        value,
        '${rest.substring(0, match.start)} ${rest.substring(match.end)}',
      );
    }

    DateTime shift(int days) =>
        DateTime(today.year, today.month, today.day + days);

    final rules = <(RegExp, DateTime? Function(Match))>[
      (RegExp(r'\bapres[- ]demain\b'), (_) => shift(2)),
      (RegExp(r'\bdemain\b'), (_) => shift(1)),
      (RegExp(r"\baujourd'?hui\b"), (_) => shift(0)),
      (RegExp(r'\bdans (\d{1,3}) jours?\b'), (m) => shift(int.parse(m[1]!))),
      (
        RegExp(r'\b(?:le |pour le )?(\d{1,2})/(\d{1,2})(?:/(\d{4}))?\b'),
        (m) {
          final day = int.parse(m[1]!);
          final month = int.parse(m[2]!);
          final year = m[3] == null ? today.year : int.parse(m[3]!);
          final date = DateTime(year, month, day);
          if (date.month != month || date.day != day) return null;
          return m[3] == null && date.isBefore(shift(0))
              ? DateTime(year + 1, month, day)
              : date;
        },
      ),
      (
        RegExp(
          r'\b(?:(?:ce |le |pour )?(?:prochain )?)(lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche)(?: prochain)?\b',
        ),
        (m) {
          final target = _days[m[1]]!;
          final delta = (target - today.weekday + 7) % 7;
          return shift(delta == 0 ? 7 : delta);
        },
      ),
    ];
    for (final (pattern, read) in rules) {
      final (value, remaining) = take(pattern, read);
      if (value != null) {
        due = value;
        rest = remaining;
        break;
      }
    }

    for (final member in members) {
      final names = {_fold(member.name), _fold(member.name.split(' ').first)}
        ..removeWhere((name) => name.isEmpty);
      for (final name in names) {
        final pattern = RegExp(
          r'\b(?:pour|a|assignee? a|confie a)\s+' + RegExp.escape(name) + r'\b',
        );
        final match = pattern.firstMatch(_fold(rest));
        if (match != null) {
          assignee = member.userId;
          rest =
              '${rest.substring(0, match.start)} ${rest.substring(match.end)}';
          break;
        }
      }
      if (assignee != null) break;
    }

    var title = rest
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'^[\s,;.:-]+|[\s,;.:-]+$'), '')
        .replaceAll(
          RegExp(r'\s+(?:pour|avant|d.ici|le|a)$', caseSensitive: false),
          '',
        )
        .trim();
    if (title.isNotEmpty) {
      title = '${title[0].toUpperCase()}${title.substring(1)}';
    }
    return DictationResult(title: title, dueOn: due, assigneeUserId: assignee);
  }
}
