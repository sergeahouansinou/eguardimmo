import 'package:eguardimmo/features/account/models/security_level.dart';
import 'package:eguardimmo/features/account/models/security_overview.dart';
import 'package:eguardimmo/features/account/utils/account_dates.dart';
import 'package:eguardimmo/features/account/utils/password_validation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../helpers/api_fixtures.dart';

SecurityOverview _overview(String fixture) => SecurityOverview.fromJson(
  (apiObject(fixture)['data']! as Map<String, Object?>),
);

SignInActivity _activity() => SignInActivity.fromJson(
  (apiObject('account/sign_in_activity')['data']! as Map<String, Object?>),
);

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  group('SecurityLevel', () {
    test('2FA absente et tentatives échouées : 2 mesures sur 4', () {
      final level = SecurityLevel.of(
        _overview('account/security'),
        _activity(),
      );
      expect(level.score, 2);
      expect(level.fraction, .5);
      expect(level.protectedAccount, isFalse);
      expect(level.title, 'Protection à renforcer');
      expect(level.measures[2].label, 'Double authentification désactivée');
    });

    test('2FA activée : la mesure change de libellé et passe au vert', () {
      final level = SecurityLevel.of(
        _overview('account/security_two_factor'),
        _activity(),
      );
      expect(level.score, 3);
      expect(level.measures[2].label, 'Double authentification activée');
      expect(level.measures[2].ok, isTrue);
    });
  });

  group('PasswordValidation', () {
    PasswordErrors check(String current, String next, String confirmation) =>
        PasswordValidation.check(
          requireCurrent: true,
          current: current,
          next: next,
          confirmation: confirmation,
        );

    test('valeurs correctes', () {
      expect(check('ancien-secret', 'nouveau1', 'nouveau1').isEmpty, isTrue);
    });

    test(
      'six caractères exactement, comptés en caractères et non en octets',
      () {
        expect(check('a', 'abcde', 'abcde').next, isNotNull);
        expect(check('a', 'abcdef', 'abcdef').next, isNull);
        expect(check('a', 'éééééé', 'éééééé').next, isNull);
      },
    );

    test('au plus 255 caractères', () {
      final long = 'a' * 256;
      expect(check('a', long, long).next, isNotNull);
    });

    test('confirmation, ancien identique et ancien manquant', () {
      expect(check('a', 'abcdef', 'abcdeg').confirmation, isNotNull);
      expect(check('abcdef', 'abcdef', 'abcdef').same, isNotNull);
      expect(check('', 'abcdef', 'abcdef').current, isNotNull);
    });

    test('sans mot de passe actuel exigé, seul le nouveau compte', () {
      final errors = PasswordValidation.check(
        requireCurrent: false,
        current: '',
        next: 'abcdef',
        confirmation: 'abcdef',
      );
      expect(errors.isEmpty, isTrue);
    });
  });

  group('AccountDates', () {
    final now = DateTime.utc(2026, 11, 15, 12);

    test('appareil courant et jamais utilisé', () {
      expect(
        AccountDates.lastSeen(null, current: true, now: now),
        'Actif maintenant',
      );
      expect(
        AccountDates.lastSeen(null, current: false, now: now),
        'Jamais utilisé',
      );
    });

    test('âge relatif en minutes, heures, jours et mois', () {
      String seen(Duration age) =>
          AccountDates.lastSeen(now.subtract(age), current: false, now: now);
      expect(
        seen(const Duration(seconds: 20)),
        'Dernière activité à l’instant',
      );
      expect(
        seen(const Duration(minutes: 5)),
        'Dernière activité il y a 5 min',
      );
      expect(seen(const Duration(hours: 3)), 'Dernière activité il y a 3 h');
      expect(seen(const Duration(days: 1)), 'Dernière activité il y a 1 jour');
      expect(seen(const Duration(days: 2)), 'Dernière activité il y a 2 jours');
      expect(seen(const Duration(days: 65)), 'Dernière activité il y a 2 mois');
    });

    test('date courte en français', () {
      expect(AccountDates.day(DateTime.utc(2026, 11, 22, 12)), '22 nov. 2026');
    });
  });
}
