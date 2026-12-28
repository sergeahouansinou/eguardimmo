import 'package:eguardimmo/features/agency/shared/planche/planche.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('l’option de valeur null (« Tous ») est bien choisie', (
    tester,
  ) async {
    final picked = <String?>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlancheStatusFilter<String?>(
            options: const [
              PlancheFilterOption(value: null, label: 'Tous'),
              PlancheFilterOption(value: 'open', label: 'Ouverts'),
            ],
            selected: 'open',
            onSelected: picked.add,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Ouverts'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tous'));
    await tester.pumpAndSettle();

    expect(picked, [null]);
  });
}
