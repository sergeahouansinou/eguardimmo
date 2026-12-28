import 'package:eguardimmo/features/agency/shared/planche/planche_extras.dart';
import 'package:eguardimmo/features/agency/shared/planche/planche_header.dart';
import 'package:eguardimmo/features/agency/shared/planche/planche_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('une page planche garde 10 px de marge, pas 20', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PlanchePage(
          header: SizedBox.shrink(),
          filters: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PlancheBigTitle(title: 'Titre'),
              PlancheFilterZone(children: [Text('Filtre')]),
            ],
          ),
          body: PlancheScroll(children: [Text('Corps')]),
        ),
      ),
    );

    for (final text in ['Titre', 'Filtre', 'Corps']) {
      expect(tester.getTopLeft(find.text(text)).dx, 10, reason: text);
    }
  });
}
