import 'dart:typed_data';

import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';
import '../../helpers/tenant_api.dart';

const _december = '01a24d18-ded6-715b-955f-c2066e226b42';
const _noticePath = '/tenant/rent/installments/$_december/notice/download';
final _pdf = Uint8List.fromList('%PDF-1.7 avis'.codeUnits);

String _euros(int minor) => Formatters.money(minor, currency: 'EUR');

Object? _decemberApi(RecordedCall call) => switch ((call.method, call.path)) {
  ('GET', '/tenant/rent/installments') => apiFixture(
    'tenant/installments_december',
  ),
  ('GET', '/tenant/rent/installments/$_december') => apiFixture(
    'tenant/installment_partial_paid',
  ),
  ('GET', '/tenant/rent/payments') => apiFixture('tenant/payments_partial'),
  ('DOWNLOAD', _noticePath) => _pdf,
  _ => tenantApi(call),
};

Future<Harness> _openDecember(
  WidgetTester tester, {
  FakeHandler handler = _decemberApi,
}) async {
  final app = await pumpApp(
    tester,
    handler: handler,
    location: RouteName.tenantRent,
    size: const Size(390, 1800),
  );
  await tester.tap(find.text('Loyer de décembre 2026').first);
  await tester.pumpAndSettle();
  return app;
}

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<void> _download(WidgetTester tester, String label) async {
  await _tap(tester, 'Documents');
  final semantics = tester.ensureSemantics();
  await tester.pump();
  await tester.tap(find.bySemanticsLabel(label));
  await tester.pumpAndSettle();
  semantics.dispose();
}

void main() {
  testWidgets('échéance partielle : payé, reste et paiement imputé', (
    tester,
  ) async {
    await _openDecember(tester);
    await _tap(tester, 'Paiements');
    expect(find.text('Règlement'), findsOneWidget);
    expect(find.text('Chronologie'), findsOneWidget);
    expect(find.text(_euros(30000)), findsNWidgets(2));
    expect(find.text(_euros(35000)), findsWidgets);
    expect(find.text('Paiement reçu · Virement'), findsOneWidget);
    expect(
      find.text(Formatters.dateLong(DateTime(2026, 12, 4))),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        RegExp('Payé ${RegExp.escape(_euros(30000))}, Reste .*réglé à'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('avis PDF : téléchargé puis remis à la feuille de partage', (
    tester,
  ) async {
    final app = await _openDecember(tester);
    await _tap(tester, 'Documents');
    expect(find.text('PDF'), findsOneWidget);

    await _download(tester, 'Télécharger l’avis (PDF)');
    final shared = app.sharer.shared.single;
    expect(shared.fileName, 'Avis-AV-2026-0001.pdf');
    expect(shared.mimeType, 'application/pdf');
    expect(shared.bytes, _pdf);
    expect(app.api.calls.where((c) => c.path == _noticePath), hasLength(1));
  });

  testWidgets('avis PDF : échec affiché, rien n’est partagé', (tester) async {
    final app = await _openDecember(
      tester,
      handler: (call) =>
          call.method == 'DOWNLOAD' ? networkFailure() : _decemberApi(call),
    );
    await _download(tester, 'Télécharger l’avis (PDF)');
    expect(find.textContaining('Connexion impossible'), findsOneWidget);
    expect(app.sharer.shared, isEmpty);
  });
}
