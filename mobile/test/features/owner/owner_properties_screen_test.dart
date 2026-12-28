import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:eguardimmo/core/widgets/tab_bar/shell_tab_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';
import 'owner_finance_api.dart';
import 'owner_property_api.dart';

const _titleA1 = 'Résidence Les Filaos · A1';
const _titleB2 = 'Résidence Les Filaos · B2';
const _titleC3 = 'Résidence Les Filaos · C3';

Future<Harness> _open(
  WidgetTester tester, {
  FakeHandler handler = ownerFinanceApi,
  Size size = const Size(390, 1200),
  double textScale = 1,
}) => openOwner(
  tester,
  RouteName.ownerProperties,
  handler: handler,
  size: size,
  textScale: textScale,
);

Finder _option(String label) => find.descendant(
  of: find.byType(PopupMenuItem<int>),
  matching: find.text(label),
);

Future<void> _pick(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip('Filtrer par statut'));
  await tester.pumpAndSettle();
  await tester.tap(_option(label));
  await tester.pumpAndSettle();
}

Object? _emptyProperties(RecordedCall call) =>
    call.method == 'GET' && call.path == '/owner/properties'
    ? {
        'data': <Object?>[],
        'meta': {'next_cursor': null},
      }
    : ownerFinanceApi(call);

void main() {
  group('199 · mes biens', () {
    testWidgets('lots sous mandat avec adresse, caractéristiques et loyer', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text('Mes biens'), findsOneWidget);
      expect(find.text('Rechercher un bien…'), findsOneWidget);
      expect(find.text('3 biens'), findsOneWidget);
      expect(find.text('Agence du Lac'), findsOneWidget);
      for (final title in [_titleA1, _titleB2, _titleC3]) {
        expect(find.text(title), findsOneWidget);
      }
      expect(
        find.text('14 avenue de la Marina, 98000 Monaco'),
        findsNWidgets(3),
      );
      expect(find.text('65 m² · Appartement'), findsOneWidget);
      expect(find.text('Pauline Martin'), findsOneWidget);
      expect(find.text('Aucun locataire'), findsOneWidget);
      expect(
        find.textContaining(
          Formatters.money(700000, currency: 'XOF'),
          findRichText: true,
        ),
        findsOneWidget,
      );
    });

    testWidgets('aucun bien : état vide et message du serveur', (tester) async {
      await _open(tester, handler: _emptyProperties);
      expect(find.text('0 bien'), findsOneWidget);
      expect(find.text('Aucun bien trouvé'), findsOneWidget);
      expect(
        find.text('Aucun bien n’est sous mandat pour le moment.'),
        findsOneWidget,
      );
      expect(find.byTooltip('Filtrer par statut'), findsNothing);
    });

    testWidgets('filtre : compteurs, puis seuls les lots concernés', (
      tester,
    ) async {
      await _open(tester);
      await tester.tap(find.byTooltip('Filtrer par statut'));
      await tester.pumpAndSettle();
      for (final label in ['Tous', 'Loués', 'Vacants', 'En retard']) {
        expect(_option(label), findsOneWidget);
      }
      await tester.tap(_option('Vacants'));
      await tester.pumpAndSettle();
      expect(find.text('1 bien'), findsOneWidget);
      expect(find.text(_titleC3), findsOneWidget);
      expect(find.text(_titleA1), findsNothing);
      await _pick(tester, 'En retard');
      expect(find.text(_titleB2), findsOneWidget);
      expect(find.text(_titleC3), findsNothing);
    });

    testWidgets('recherche : filtre par locataire, puis aucun résultat', (
      tester,
    ) async {
      await _open(tester);
      await tester.enterText(find.byType(TextField), 'pauline');
      await tester.pumpAndSettle();
      expect(find.text('1 bien'), findsOneWidget);
      expect(find.text(_titleA1), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'zzzz');
      await tester.pumpAndSettle();
      expect(find.text('Aucun bien trouvé'), findsOneWidget);
      expect(
        find.text('Modifiez votre recherche ou le filtre.'),
        findsOneWidget,
      );
    });

    testWidgets('échec du chargement : message puis « Réessayer »', (
      tester,
    ) async {
      var fail = true;
      await _open(
        tester,
        handler: failing(
          ownerFinanceApi,
          (call) => call.path == '/owner/properties',
          failure: () => fail,
        ),
      );
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      fail = false;
      await tapText(tester, 'Réessayer');
      expect(find.text(_titleA1), findsOneWidget);
    });

    testWidgets('toucher un bien ouvre sa fiche', (tester) async {
      final app = await _open(tester);
      await tapText(tester, _titleB2);
      expect(
        app.router.current,
        const AppLocation(RouteName.ownerProperty, ResourceArgs(unitB2)),
      );
    });

    testWidgets('feuille d’actions : fiche du bien', (tester) async {
      final app = await _open(tester);
      await tapTooltip(tester, 'Actions pour $_titleA1');
      expect(find.text('Voir la fiche'), findsOneWidget);
      expect(find.text('Relevés de gestion'), findsOneWidget);
      expect(find.text('Écrire à l’agence'), findsOneWidget);
      await tester.tap(find.text('Voir la fiche'));
      await tester.pumpAndSettle();
      expect(
        app.router.current,
        const AppLocation(RouteName.ownerProperty, ResourceArgs(unitA1)),
      );
    });

    testWidgets('feuille d’actions : relevés de gestion', (tester) async {
      final app = await _open(tester);
      await tapTooltip(tester, 'Actions pour $_titleA1');
      await tester.tap(find.text('Relevés de gestion'));
      await tester.pumpAndSettle();
      expect(app.router.current, const AppLocation(RouteName.ownerStatement));
    });

    testWidgets('feuille d’actions : écrire à l’agence ouvre la messagerie', (
      tester,
    ) async {
      final app = await _open(tester);
      await tapTooltip(tester, 'Actions pour $_titleA1');
      await tester.tap(find.text('Écrire à l’agence'));
      await tester.pumpAndSettle();
      expect(app.router.stack, const [
        AppLocation(RouteName.ownerProperties),
        AppLocation(RouteName.agencyMessages),
      ]);
      await tester.tap(find.bySemanticsLabel('Retour'));
      await tester.pumpAndSettle();
      expect(app.router.stack, const [AppLocation(RouteName.ownerProperties)]);
      expect(find.byType(ShellTabBar), findsOneWidget);
    });

    testWidgets('feuille d’actions : « Fermer » ne navigue pas', (
      tester,
    ) async {
      final app = await _open(tester);
      await tapTooltip(tester, 'Actions pour $_titleA1');
      await tester.tap(find.text('Fermer'));
      await tester.pumpAndSettle();
      expect(find.text('Voir la fiche'), findsNothing);
      expect(
        app.router.current,
        isNot(const AppLocation(RouteName.ownerProperty)),
      );
    });

    testWidgets('320 px et texte ×1,6 : aucun débordement', (tester) async {
      await _open(tester, size: const Size(320, 800), textScale: 1.6);
      expect(find.text('Mes biens'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
