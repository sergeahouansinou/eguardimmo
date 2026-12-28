import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/features/agency/ui/ag_controls.dart';
import 'package:eguardimmo/features/agency/ui/ag_form.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// La saisie est déjà dans une boîte : le thème ne doit pas en ajouter une.
Future<void> _expectBare(WidgetTester tester, Widget field) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: field),
    ),
  );
  final input = tester.widget<InputDecorator>(find.byType(InputDecorator));
  final decoration = input.decoration;
  expect(decoration.filled, isFalse);
  expect(decoration.enabledBorder, InputBorder.none);
  expect(decoration.focusedBorder, InputBorder.none);
}

void main() {
  testWidgets('recherche agence sans second cadre', (tester) async {
    await _expectBare(
      tester,
      AgSearchField(hint: 'Nom', semanticLabel: 'Nom', onChanged: (_) {}),
    );
  });

  testWidgets('saisie en ligne sans second cadre', (tester) async {
    await _expectBare(tester, const AgInlineInput(hint: 'Nom'));
  });
}
