import 'package:eguardimmo/features/account/models/appearance_mode.dart';
import 'package:eguardimmo/features/account/utils/account_dates.dart';
import 'package:eguardimmo/features/account/utils/country_search.dart';
import 'package:eguardimmo/features/account/utils/profile_validation.dart';
import 'package:eguardimmo/features/account/utils/space_labels.dart';
import 'package:eguardimmo/features/account/widgets/country_flag.dart';
import 'package:eguardimmo/features/auth/models/app_user.dart';
import 'package:eguardimmo/features/auth/models/auth_country.dart';
import 'package:eguardimmo/features/profiles/models/app_profile.dart';
import 'package:eguardimmo/features/profiles/services/profiles_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';

ProfileErrors _check({
  String name = 'Koffi Adjovi',
  String phone = '+33 6 12 34 56 78',
  String email = 'koffi@exemple.fr',
}) => ProfileValidation.check(name: name, phone: phone, email: email);

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  group('validation du profil', () {
    test('des valeurs correctes ne donnent aucune erreur', () {
      expect(_check().isEmpty, isTrue);
      expect(_check(phone: '').isEmpty, isTrue);
    });

    test('le nom : 2 caractères au moins, ni chevrons ni contrôle', () {
      expect(_check(name: ' A ').name, ProfileValidation.nameTooShort);
      expect(_check(name: '').name, ProfileValidation.nameTooShort);
      expect(_check(name: 'Aa').name, isNull);
      expect(_check(name: 'Koffi <b>').name, ProfileValidation.nameForbidden);
      expect(
        _check(name: 'Koffi\nAdjovi').name,
        ProfileValidation.nameForbidden,
      );
      expect(_check(name: 'A' * 256).name, ProfileValidation.nameForbidden);
      expect(_check(name: 'A' * 255).name, isNull);
    });

    test('le téléphone : chiffres, +, espaces, points, tirets, 32 au plus', () {
      expect(_check(phone: '+33 (0)6.12-34').phone, isNull);
      expect(_check(phone: 'abc').phone, ProfileValidation.phoneInvalid);
      expect(_check(phone: '+33;6').phone, ProfileValidation.phoneInvalid);
      expect(_check(phone: '1' * 33).phone, ProfileValidation.phoneInvalid);
      expect(_check(phone: '1' * 32).phone, isNull);
    });

    test('l’e-mail : forme valide et 254 caractères au plus', () {
      expect(_check(email: 'a@b.fr').email, isNull);
      expect(_check(email: 'a@b').email, ProfileValidation.emailInvalid);
      expect(_check(email: 'a b@c.fr').email, ProfileValidation.emailInvalid);
      expect(_check(email: '').email, ProfileValidation.emailInvalid);
      expect(
        _check(email: '${'a' * 250}@b.fr').email,
        ProfileValidation.emailInvalid,
      );
    });
  });

  group('recherche de pays', () {
    const all = AuthCountries.all;

    test('sans saisie, tous les pays restent', () {
      expect(CountrySearch.filter(all, '  '), all);
    });

    test('accents et casse sont ignorés', () {
      expect(CountrySearch.fold(' Côte d’Ivoire '), 'cote d\'ivoire');
      final names = CountrySearch.filter(all, 'BENIN').map((c) => c.name);
      expect(names, ['Bénin']);
    });

    test('l’indicatif et la devise comptent', () {
      expect(
        CountrySearch.filter(all, '+229').map((c) => c.code),
        contains('BJ'),
      );
      final xof = CountrySearch.filter(all, 'xof');
      expect(xof, isNotEmpty);
      expect(xof.every((c) => c.currency == 'XOF'), isTrue);
    });

    test('aucun résultat pour une saisie inconnue', () {
      expect(CountrySearch.filter(all, 'zzzz'), isEmpty);
    });
  });

  group('espaces du compte', () {
    String sub(AppProfile profile) => SpaceLabels.subtitle(profile);

    test('agence : espace professionnel et rôle', () {
      const agency = AppProfile(
        id: 'org:1',
        kind: ProfileKind.agency,
        label: 'Agence',
        role: 'admin',
      );
      expect(sub(agency), 'Espace professionnel · Administrateur');
      expect(
        sub(
          const AppProfile(
            id: 'org:1',
            kind: ProfileKind.agency,
            label: 'Agence',
          ),
        ),
        'Espace professionnel',
      );
    });

    test('propriétaire et locataire : nombre de mandats et de baux', () {
      AppProfile owner(int? count) => AppProfile(
        id: 'owner',
        kind: ProfileKind.owner,
        label: 'Propriétaire mandant',
        count: count,
      );
      expect(sub(owner(1)), '1 mandat');
      expect(sub(owner(2)), '2 mandats');
      expect(sub(owner(null)), 'Espace propriétaire');
      const tenant = AppProfile(
        id: 'tenant',
        kind: ProfileKind.tenant,
        label: 'Locataire',
        count: 3,
      );
      expect(sub(tenant), '3 baux');
    });

    test('propriétaire en nom propre : rôle dans l’organisation', () {
      const individual = AppProfile(
        id: 'org:2',
        kind: ProfileKind.owner,
        label: 'Koffi Adjovi',
        organization: '2',
        role: 'owner',
      );
      expect(sub(individual), 'Espace propriétaire · Titulaire');
    });
  });

  test('la dernière connexion s’écrit comme dans la maquette', () {
    expect(
      AccountDates.login(DateTime(2026, 11, 22, 8, 14)),
      '22 nov. 2026 · 08:14',
    );
  });

  test('le compte lit les deux dernières connexions de /me', () {
    final user = AppUser.fromJson(
      (apiObject('account/me_with_history')['data']! as Map).cast(),
    );
    expect(user.lastLoginAt, DateTime.parse('2026-11-22T08:14:00+00:00'));
    expect(user.previousLoginAt, DateTime.parse('2026-11-20T19:02:00+00:00'));
    final fresh = AppUser.fromJson((Fixtures.me()['data']! as Map).cast());
    expect(fresh.lastLoginAt, DateTime.parse('2026-11-21T08:00:00+00:00'));
    expect(fresh.previousLoginAt, isNull);
  });

  test(
    'les profils lisent le rôle et le nombre de liens de /me/profiles',
    () async {
      final api = FakeApiClient(
        (_) => Fixtures.profiles([
          Fixtures.organizationProfile(kind: 'agency'),
          Fixtures.ownerProfile(),
          Fixtures.tenantProfile(),
          Fixtures.operatorProfile(),
        ]),
      );

      final profiles = await ProfilesService(api).fetch();

      expect(profiles.map((p) => p.kind), [
        ProfileKind.traveler,
        ProfileKind.agency,
        ProfileKind.owner,
        ProfileKind.tenant,
      ]);
      expect(profiles[1].role, 'owner');
      expect(profiles[2].count, 2);
      expect(profiles[3].count, 1);
    },
  );

  test('l’apparence inconnue retombe sur « selon l’appareil »', () {
    expect(AppearanceMode.fromCode('dark'), AppearanceMode.dark);
    expect(AppearanceMode.fromCode('light').themeMode, ThemeMode.light);
    expect(AppearanceMode.fromCode(null), AppearanceMode.system);
    expect(AppearanceMode.fromCode('auto'), AppearanceMode.system);
  });

  test(
    'les dix drapeaux des planches existent, les autres pays ont une tuile',
    () {
      for (final code in [
        'FR',
        'BE',
        'LU',
        'CA',
        'BJ',
        'CI',
        'SN',
        'TG',
        'CH',
        'CM',
      ]) {
        expect(CountryFlag.has(code), isTrue, reason: code);
      }
      expect(CountryFlag.has('DZ'), isFalse);
      expect(CountryFlag.has(CountryFlag.english), isTrue);
    },
  );
}
