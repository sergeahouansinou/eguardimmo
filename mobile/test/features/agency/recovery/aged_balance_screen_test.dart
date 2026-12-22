import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter_test/flutter_test.dart';

import 'recovery_harness.dart';

void main() {
  group('balance âgée', () {
    testWidgets('tranches et baux', (tester) async {
      await openRecovery(tester, path: RouteName.agencyAgedBalance);
      expect(find.text('Balance âgée'), findsOneWidget);
      expect(find.textContaining('BL-2026-71891'), findsOneWidget);
      expect(find.textContaining('Total échu'), findsOneWidget);
    });
  });
}
