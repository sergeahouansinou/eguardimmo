import 'package:eguardimmo/features/agency/forms/select_field.dart';
import 'package:eguardimmo/features/agency/money/widgets/choice_select.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Le sélecteur intitulé [label], quel que soit le composant qui le dessine.
Finder selector(String label) => find.byWidgetPredicate(
  (w) =>
      (w is SelectField && w.label == label) ||
      (w is ChoiceSelect && w.label == label),
  description: 'sélecteur « $label »',
);

Future<void> openSelector(WidgetTester tester, String label) async {
  await tester.ensureVisible(selector(label));
  await tester.pumpAndSettle();
  final box = find.descendant(
    of: selector(label),
    matching: find.byType(InputDecorator),
  );
  await tester.tap(box);
  await tester.pumpAndSettle();
}

Future<void> choose(WidgetTester tester, String label, String option) async {
  await openSelector(tester, label);
  await tester.ensureVisible(find.text(option).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

/// Ouvre le sélecteur [label], vérifie ses options puis referme la feuille.
Future<void> expectOptions(
  WidgetTester tester,
  String label, {
  List<String> present = const [],
  List<String> absent = const [],
}) async {
  await openSelector(tester, label);
  for (final option in present) {
    expect(find.text(option), findsWidgets, reason: option);
  }
  for (final option in absent) {
    expect(find.text(option), findsNothing, reason: option);
  }
  await tester.tapAt(const Offset(5, 5));
  await tester.pumpAndSettle();
}
