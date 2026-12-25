import 'package:eguardimmo/features/account/models/consents.dart';
import 'package:eguardimmo/features/account/services/consent_service.dart';
import 'package:eguardimmo/features/notifications/services/notifications_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';

void main() {
  String? account;
  late ConsentService service;

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'consent.audience': true,
      'consent.personalized': true,
    });
    account = 'compte-a';
    service = ConsentService(
      NotificationsService(
        FakeApiClient((_) => apiFixture('account/consent_preferences')),
      ),
      accountId: () => account,
    );
  });

  test('les anciennes clés globales ne valent pour aucun compte', () async {
    final consents = await service.read();
    expect(consents.audience, isFalse);
    expect(consents.personalized, isFalse);
  });

  test('chaque compte retrouve son seul choix', () async {
    await service.save(ConsentKind.audience, true);
    await service.save(ConsentKind.personalized, true);
    final mine = await service.read();
    expect(mine.audience, isTrue);
    expect(mine.personalized, isTrue);

    account = 'compte-b';
    final other = await service.read();
    expect(other.audience, isFalse);
    expect(other.personalized, isFalse);

    account = 'compte-a';
    expect((await service.read()).audience, isTrue);
  });

  test('sans compte : aucun consentement, rien d’enregistré', () async {
    account = null;
    expect((await service.read()).audience, isFalse);
    await expectLater(
      service.save(ConsentKind.audience, true),
      throwsStateError,
    );
  });
}
