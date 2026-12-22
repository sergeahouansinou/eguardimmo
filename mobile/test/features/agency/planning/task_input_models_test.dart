import 'package:eguardimmo/features/agency/planning/models/date_input.dart';
import 'package:eguardimmo/features/agency/planning/models/planning_drafts.dart';
import 'package:eguardimmo/features/agency/planning/models/planning_enums.dart';
import 'package:eguardimmo/features/agency/planning/models/planning_member.dart';
import 'package:eguardimmo/features/agency/planning/models/task_dictation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import 'planning_fixtures.dart';

final _today = DateTime(2026, 12, 21);

List<PlanningMember> _members() =>
    (apiObject('agency/planning/members')['data']! as List<Object?>)
        .cast<Map<String, Object?>>()
        .map(PlanningMember.fromJson)
        .where((member) => member.isAssignable)
        .toList();

DictationResult _parse(String text) =>
    TaskDictation.parse(text, today: _today, members: _members());

void main() {
  group('saisie de date', () {
    test('JJ/MM/AAAA valide', () {
      expect(DateInput.parse('22/12/2026'), DateTime(2026, 12, 22));
      expect(DateInput.parse(' 01/02/2027 '), DateTime(2027, 2));
    });

    test('formats et dates impossibles refusés', () {
      for (final text in [
        '',
        '22/12/26',
        '2026-12-22',
        '31/02/2026',
        '00/12/2026',
        '22/13/2026',
        '22/12/2000',
        '22/12/2100',
      ]) {
        expect(DateInput.parse(text), isNull, reason: text);
      }
    });

    test('affichage sur deux chiffres', () {
      expect(DateInput.format(DateTime(2026, 1, 5)), '05/01/2026');
    });

    test('heure HH:MM', () {
      expect(TimeInput.isValid('07:00'), isTrue);
      expect(TimeInput.isValid(' 23:59 '), isTrue);
      expect(TimeInput.isValid('24:00'), isFalse);
      expect(TimeInput.isValid('7:00'), isFalse);
      expect(TimeInput.isValid('12:60'), isFalse);
    });

    test('la frappe insère les « / » et plafonne à huit chiffres', () {
      final formatter = DateSlashFormatter();
      TextEditingValue type(String text) => formatter.formatEditUpdate(
        TextEditingValue.empty,
        TextEditingValue(text: text),
      );
      expect(type('2').text, '2');
      expect(type('221').text, '22/1');
      expect(type('22122026').text, '22/12/2026');
      expect(type('221220269999').text, '22/12/2026');
      expect(type('22/12/2026').text, '22/12/2026');
      expect(type('ab22').text, '22');
    });

    test('la frappe insère le « : » d’une heure', () {
      final formatter = TimeColonFormatter();
      TextEditingValue type(String text) => formatter.formatEditUpdate(
        TextEditingValue.empty,
        TextEditingValue(text: text),
      );
      expect(type('07').text, '07');
      expect(type('0730').text, '07:30');
      expect(type('073099').text, '07:30');
    });
  });

  group('brouillon de tâche', () {
    final draft = TaskDraft(
      title: 'Relever les compteurs',
      dueOn: DateTime(2026, 12, 22),
      priority: TaskPriority.low,
      assigneeUserId: selfUserId,
      remindDaysBefore: 2,
    );

    test('corps envoyé : tous les champs, vides à null', () {
      expect(draft.toJson(), {
        'title': 'Relever les compteurs',
        'due_on': '2026-12-22',
        'assignee_user_id': selfUserId,
        'priority': 'low',
        'remind_days_before': 2,
        'property_id': null,
        'unit_id': null,
        'lease_id': null,
      });
    });

    test('empreinte : change avec le contenu, stable sinon', () {
      final same = TaskDraft(
        title: 'Relever les compteurs',
        dueOn: DateTime(2026, 12, 22),
        priority: TaskPriority.low,
        assigneeUserId: selfUserId,
        remindDaysBefore: 2,
      );
      final other = TaskDraft(
        title: 'Autre',
        dueOn: DateTime(2026, 12, 22),
        priority: TaskPriority.low,
      );
      expect(same.fingerprint, draft.fingerprint);
      expect(other.fingerprint, isNot(draft.fingerprint));
    });
  });

  group('dictée', () {
    test('titre seul : rien d’autre n’est deviné', () {
      final result = _parse('relever les compteurs');
      expect(result.title, 'Relever les compteurs');
      expect(result.dueOn, isNull);
      expect(result.assigneeUserId, isNull);
    });

    test('demain et après-demain', () {
      expect(
        _parse('appeler le plombier demain').dueOn,
        DateTime(2026, 12, 22),
      );
      expect(
        _parse('appeler le plombier après-demain').dueOn,
        DateTime(2026, 12, 23),
      );
      expect(_parse('appeler le plombier demain').title, 'Appeler le plombier');
    });

    test('aujourd’hui et dans N jours', () {
      expect(_parse('payer la facture aujourd’hui').dueOn, _today);
      expect(
        _parse('payer la facture dans 3 jours').dueOn,
        DateTime(2026, 12, 24),
      );
    });

    test('jour de la semaine : le prochain, jamais aujourd’hui', () {
      expect(_parse('visite vendredi').dueOn, DateTime(2026, 12, 25));
      expect(_parse('visite lundi').dueOn, DateTime(2026, 12, 28));
    });

    test('date numérique : sans année, ou passée → année suivante', () {
      expect(_parse('contrôle le 28/12').dueOn, DateTime(2026, 12, 28));
      expect(_parse('contrôle le 05/01').dueOn, DateTime(2027, 1, 5));
      expect(_parse('contrôle le 05/01/2028').dueOn, DateTime(2028, 1, 5));
      expect(_parse('contrôle le 31/02').dueOn, isNull);
    });

    test('responsable : prénom ou nom complet, accents ignorés', () {
      expect(
        _parse('relever les compteurs pour Esther').assigneeUserId,
        colleagueUserId,
      );
      expect(
        _parse('relever les compteurs pour esther sossoukpe').assigneeUserId,
        colleagueUserId,
      );
      expect(
        _parse('relever les compteurs pour Agence').assigneeUserId,
        selfUserId,
      );
    });

    test('un membre sans compte actif n’est pas assignable', () {
      expect(
        _parse('relever les compteurs pour Samson').assigneeUserId,
        isNull,
      );
    });

    test('phrase complète : titre nettoyé', () {
      final result = _parse('Relever les compteurs d’eau demain, pour Esther');
      expect(result.title, 'Relever les compteurs d’eau');
      expect(result.dueOn, DateTime(2026, 12, 22));
      expect(result.assigneeUserId, colleagueUserId);
    });

    test('phrase vide : titre vide', () {
      expect(_parse('   ').title, isEmpty);
    });
  });
}
