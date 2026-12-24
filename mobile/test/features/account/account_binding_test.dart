import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/auth/viewmodels/session_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import 'security_backend.dart';

const _secondToken = '8|jeton-du-compte-b';

class _TwoAccounts() {
  final first = SecurityBackend();
  final second = SecurityBackend(singleDevice: true, noRequests: true);
  var secondActive = false;

  Object? handle(RecordedCall call) {
    if (call.method == 'GET' && call.path == '/me') {
      return {
        'data': {
          ...(Fixtures.me()['data']! as Map<String, Object?>),
          'id': secondActive ? 'u2' : 'u1',
        },
      };
    }
    return (secondActive ? second : first).handle(call);
  }
}

Future<void> _switchAccount(WidgetTester tester, _TwoAccounts accounts) async {
  final session = Provider.of<SessionViewModel>(
    tester.element(find.byType(MaterialApp)),
    listen: false,
  );
  accounts.secondActive = true;
  await session.signIn(_secondToken);
  await settle(tester);
}

void main() {
  testWidgets(
    'sessions : un autre compte ne voit pas les appareils du premier',
    (tester) async {
      final accounts = _TwoAccounts();
      await pumpAccountWith(tester, RouteName.accountDevices, accounts.handle);
      expect(find.text('Pixel de Jeanne'), findsOneWidget);

      await _switchAccount(tester, accounts);
      expect(find.text('Pixel de Jeanne'), findsNothing);
      expect(find.text('iPhone de Jeanne'), findsOneWidget);
    },
  );

  testWidgets(
    'confidentialité : les demandes du premier compte disparaissent',
    (tester) async {
      final accounts = _TwoAccounts();
      await pumpAccountWith(tester, RouteName.accountPrivacy, accounts.handle);
      expect(accounts.first.calls('GET', '/privacy/requests'), hasLength(1));

      await _switchAccount(tester, accounts);
      expect(accounts.second.calls('GET', '/privacy/requests'), hasLength(1));
      expect(
        accounts.second.calls('GET', '/notifications/preferences'),
        hasLength(1),
      );
    },
  );

  testWidgets('sécurité : le second compte recharge son propre état', (
    tester,
  ) async {
    final accounts = _TwoAccounts();
    await pumpAccountWith(tester, RouteName.accountSecurity, accounts.handle);
    expect(accounts.first.calls('GET', '/me/security'), hasLength(1));

    await _switchAccount(tester, accounts);
    expect(accounts.second.calls('GET', '/me/security'), hasLength(1));
    expect(accounts.second.calls('GET', '/me/devices'), hasLength(1));
  });

  testWidgets(
    'suppression : l’état de sécurité est rechargé pour le nouveau compte',
    (tester) async {
      final accounts = _TwoAccounts();
      await pumpAccountWith(tester, RouteName.accountDeletion, accounts.handle);
      expect(accounts.first.calls('GET', '/me/security'), hasLength(1));

      await _switchAccount(tester, accounts);
      expect(accounts.second.calls('GET', '/me/security'), hasLength(1));
    },
  );
}
