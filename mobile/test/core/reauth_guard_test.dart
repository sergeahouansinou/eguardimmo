import 'package:dio/dio.dart';
import 'package:eguardimmo/core/reauth/reauth_guard.dart';
import 'package:eguardimmo/core/services/api_client.dart';
import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../helpers/fakes.dart';
import '../helpers/stub_adapter.dart';

void main() {
  late StubAdapter adapter;
  late ApiClient api;
  var proofStatus = 200;

  var calls = 0;

  setUp(() {
    calls = 0;
    proofStatus = 200;
    adapter = StubAdapter((options) {
      if (options.path.endsWith('/auth/reauthentication')) {
        return proofStatus == 200
            ? const StubResponse(200, {
                'data': {'method': 'totp'},
              })
            : StubResponse(proofStatus, {
                'message': 'Refusé.',
                'code': 'reauthentication_invalid',
              });
      }
      calls += 1;
      return calls == 1
          ? const StubResponse(403, {
              'message': 'Confirmation requise.',
              'code': 'reauthentication_required',
            })
          : const StubResponse(200, {'ok': true});
    });
    api = ApiClient(
      baseUrl: 'https://api.test/api/v1',
      tokenStorage: MemoryTokenStorage('1|jeton'),
      dio: Dio()..httpClientAdapter = adapter,
    );
  });

  Future<Future<Object?> Function()> mount(WidgetTester tester) async {
    late BuildContext captured;
    await tester.pumpWidget(
      Provider<ApiClient>.value(
        value: api,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Builder(
            builder: (context) {
              captured = context;
              return const Scaffold(body: SizedBox());
            },
          ),
        ),
      ),
    );
    return () =>
        ReauthGuard.run<Object?>(captured, () => api.post('/org/x/action'));
  }

  testWidgets('403 reauthentication_required : feuille, preuve, puis rejeu', (
    tester,
  ) async {
    final run = await mount(tester);
    final result = run();
    await tester.pumpAndSettle();
    expect(find.text('Confirmez votre identité'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), '123456');
    await tester.tap(find.text('Confirmer'));
    await tester.pumpAndSettle();
    expect(await result, {'ok': true});
    expect(calls, 2);
    final proof = adapter.requests.firstWhere(
      (r) => r.path.endsWith('/auth/reauthentication'),
    );
    expect(proof.data, {'code': '123456'});
  });

  testWidgets('preuve refusée : message et pas de rejeu', (tester) async {
    proofStatus = 422;
    final run = await mount(tester);
    final result = run();
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '000000');
    await tester.tap(find.text('Confirmer'));
    await tester.pumpAndSettle();
    expect(
      find.text('Information incorrecte ou déjà utilisée.'),
      findsOneWidget,
    );
    expect(calls, 1);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(await result, isNull);
  });

  testWidgets('une autre erreur 403 remonte sans feuille', (tester) async {
    adapter = StubAdapter(
      (_) => const StubResponse(403, {
        'message': 'Authentification à deux facteurs requise.',
        'code': 'two_factor_required',
      }),
    );
    api = ApiClient(
      baseUrl: 'https://api.test/api/v1',
      tokenStorage: MemoryTokenStorage('1|jeton'),
      dio: Dio()..httpClientAdapter = adapter,
    );
    final run = await mount(tester);
    final outcome = expectLater(run(), throwsA(isA<ApiException>()));
    await tester.pumpAndSettle();
    await outcome;
    expect(find.text('Confirmez votre identité'), findsNothing);
  });
}
