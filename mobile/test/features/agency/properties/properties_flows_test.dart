import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/properties/models/drafts.dart';
import 'package:eguardimmo/features/agency/properties/widgets/photo_cell.dart';
import 'package:flutter_test/flutter_test.dart';

import 'properties_api.dart';
import 'properties_harness.dart';

void main() {
  group('parcours nominaux', () {
    testWidgets('création d’un bien : requête complète, formulaire refermé', (
      tester,
    ) async {
      final (app, _) = await openProperties(
        tester,
        route: RouteName.agencyPropertyForm,
        arguments: const PropertyFormArgs(),
      );
      await tester.enterText(fieldAt(0), 'Résidence Neuve');
      await tester.enterText(fieldAt(1), '8 avenue des Palmiers');
      await tester.enterText(fieldAt(4), 'Cotonou');
      await tester.enterText(fieldAt(6), '4');
      await tapText(tester, 'Enregistrer');
      final post = writesOf(app).single;
      expect(post.method, 'POST');
      expect(post.path, endsWith('/properties'));
      final body = bodyOf(post);
      expect(body['name'], 'Résidence Neuve');
      expect(body.containsKey('lock_version'), isFalse);
      expect((body['address']! as Map)['city'], 'Cotonou');
      expect(find.text('Nom du bien *'), findsNothing);
    });

    testWidgets('archivage d’un bien : requête envoyée après confirmation', (
      tester,
    ) async {
      final (app, _) = await openProperties(
        tester,
        route: RouteName.agencyProperty,
        arguments: const ResourceArgs(propertyVilla),
      );
      await tapText(tester, 'Annonce');
      await tapText(tester, 'Archiver le bien');
      expect(writesOf(app), isEmpty);
      await tapText(tester, 'Oui, archiver');
      final post = writesOf(app).single;
      expect(post.method, 'POST');
      expect(post.path, endsWith('/properties/$propertyVilla/archive'));
    });

    testWidgets('photo du lot : la feuille s’ouvre avec les actions', (
      tester,
    ) async {
      await openProperties(
        tester,
        route: RouteName.agencyUnit,
        arguments: const ResourceArgs(unitA1, tab: 1),
      );
      await tester.ensureVisible(find.byType(PhotoCell).last);
      await tester.tap(find.byType(PhotoCell).last, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('Définir comme couverture'), findsOneWidget);
      expect(find.text('Légende'), findsWidgets);
    });
  });
}
