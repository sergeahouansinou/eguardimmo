import 'package:eguardimmo/features/agency/money/money_route_names.dart';
import 'package:flutter_test/flutter_test.dart';

import 'regularization_harness.dart';

void main() {
  testWidgets('liste des exercices à 320 px', (tester) async {
    await openCharges(tester, MoneyRoutes.exercises);
    expect(tester.takeException(), isNull);
    expect(find.text('Résidence Roy'), findsWidgets);
    expect(find.text('Ajouter'), findsOneWidget);
  });
}
