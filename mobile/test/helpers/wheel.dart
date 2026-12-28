import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

CupertinoDatePicker _wheel(WidgetTester tester) =>
    tester.widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker));

DateTime wheelDate(WidgetTester tester) => _wheel(tester).initialDateTime;

/// Place les roulettes sur [date] puis valide, dans les bornes du champ.
Future<void> pickOnWheel(WidgetTester tester, DateTime date) async {
  final wheel = _wheel(tester);
  if (wheel.minimumDate case final first?) {
    expect(date.isBefore(first), isFalse, reason: 'date avant la borne');
  }
  if (wheel.maximumDate case final last?) {
    expect(date.isAfter(last), isFalse, reason: 'date après la borne');
  }
  wheel.onDateTimeChanged(date);
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}
