import 'package:eguardimmo/features/agency/kit/kit_controls.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/wheel.dart';
import 'support/mandate_dates.dart';
import 'support/mandates_api.dart';
import 'support/mandates_harness.dart';

Future<void> pickEarlierEnd(WidgetTester tester) async {
  await tester.ensureVisible(pickField('Prend fin le'));
  await tester.tap(pickField('Prend fin le'));
  await tester.pumpAndSettle();
  await pickOnWheel(tester, todayAtMidnight());
}

void main() {
  group('fin de mandat', () {
    testWidgets(
      'la feuille propose préavis, fin à trois mois, motifs et fin amiable',
      (tester) async {
        await openMandate(tester);
        await tapText(tester, 'Mettre fin au mandat');
        expect(fieldLabel('Préavis donné le'), findsOneWidget);
        expect(fieldLabel('Prend fin le'), findsOneWidget);
        expect(fieldLabel('Motif'), findsOneWidget);
        await tapText(tester, 'Vente du bien');
        expect(find.text('Vente du bien'), findsNWidgets(2));
        for (final reason in [
          'Vente du bien',
          'Reprise par le propriétaire',
          'Changement d’agence',
          'Manquement',
        ]) {
          expect(find.text(reason), findsWidgets, reason: reason);
        }
        await tester.tap(find.text('Vente du bien').last);
        await tester.pumpAndSettle();
        expect(find.text('Fin amiable'), findsOneWidget);
        expect(
          find.text('Sans respecter le préavis de 3 mois'),
          findsOneWidget,
        );
        expect(find.text('Retour'), findsOneWidget);
      },
    );

    testWidgets('Retour referme la feuille sans rien envoyer', (tester) async {
      final server = MandatesApi();
      await openMandate(tester, server: server);
      await tapText(tester, 'Mettre fin au mandat');
      await tapText(tester, 'Retour');
      expect(fieldLabel('Préavis donné le'), findsNothing);
      expect(server.writes, isEmpty);
    });

    testWidgets(
      'une fin avant le préavis légal est refusée sans appel serveur',
      (tester) async {
        final server = MandatesApi();
        await openMandate(tester, server: server);
        await tapText(tester, 'Mettre fin au mandat');
        await pickEarlierEnd(tester);
        await tapLast(tester, 'Mettre fin');
        expect(
          find.textContaining(
            'Préavis de 3 mois : la fin ne peut pas intervenir avant le',
          ),
          findsOneWidget,
        );
        expect(
          server.reads.where((c) => c.path.contains('termination')),
          isEmpty,
        );
        expect(server.writes, isEmpty);
      },
    );

    testWidgets('la fin amiable lève le préavis et mène à l’aperçu', (
      tester,
    ) async {
      final server = MandatesApi();
      await openMandate(tester, server: server);
      await tapText(tester, 'Mettre fin au mandat');
      await pickEarlierEnd(tester);
      await tester.tap(
        find.byWidgetPredicate(
          (widget) => widget is KitSwitch && widget.label == 'Fin amiable',
        ),
      );
      await tester.pumpAndSettle();
      await tapLast(tester, 'Mettre fin');
      expect(find.text('Clôture du mandat'), findsOneWidget);
      await tapText(tester, 'Confirmer la fin');
      final body = server.bodyOf(server.writesTo('POST', '/terminate').single);
      expect(body['amicable'], isTrue);
      expect(body['effective_on'], isoToday());
    });

    testWidgets(
      'l’aperçu est lu au serveur et rien n’est envoyé avant confirmation',
      (tester) async {
        final server = MandatesApi();
        await openMandate(tester, server: server);
        await tapText(tester, 'Mettre fin au mandat');
        await tapLast(tester, 'Mettre fin');
        expect(find.text('Clôture du mandat'), findsOneWidget);
        expect(find.text('Impayés des locataires'), findsOneWidget);
        expect(find.text('Confirmer la fin'), findsOneWidget);
        final preview = server.reads.singleWhere(
          (c) => c.path.endsWith('/termination-preview'),
        );
        expect(preview.query, {
          'notice_given_on': isoToday(),
          'effective_on': isoInThreeMonths(),
        });
        expect(server.writes, isEmpty);
      },
    );

    testWidgets('revenir de l’aperçu n’envoie rien', (tester) async {
      final server = MandatesApi();
      await openMandate(tester, server: server);
      await tapText(tester, 'Mettre fin au mandat');
      await tapLast(tester, 'Mettre fin');
      await tapLast(tester, 'Retour');
      expect(find.text('Clôture du mandat'), findsNothing);
      expect(server.writes, isEmpty);
    });

    testWidgets('confirmer envoie la fin de mandat avec la lock_version', (
      tester,
    ) async {
      final server = MandatesApi();
      await openMandate(tester, server: server);
      await tapText(tester, 'Mettre fin au mandat');
      await tapText(tester, 'Vente du bien');
      await tapText(tester, 'Changement d’agence');
      await tapLast(tester, 'Mettre fin');
      await tapText(tester, 'Confirmer la fin');
      expect(server.bodyOf(server.writesTo('POST', '/terminate').single), {
        'lock_version': 3,
        'notice_given_on': isoToday(),
        'effective_on': isoInThreeMonths(),
        'reason': 'Changement d’agence',
        'amicable': false,
      });
      expect(find.textContaining('Mandat terminé, fin au'), findsOneWidget);
    });

    testWidgets('un aperçu en panne ne permet pas de confirmer', (
      tester,
    ) async {
      final server = MandatesApi()
        ..script['GET /reporting/mandates/$activeId/termination-preview'] = [
          networkFailure(),
        ];
      await openMandate(tester, server: server);
      await tapText(tester, 'Mettre fin au mandat');
      await tapLast(tester, 'Mettre fin');
      expect(find.text('Réessayer'), findsOneWidget);
      await tester.tap(find.text('Confirmer la fin'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(server.writes, isEmpty);
      await tapText(tester, 'Réessayer');
      expect(find.text('Impayés des locataires'), findsOneWidget);
    });
  });
}
