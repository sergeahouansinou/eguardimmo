import 'package:eguardimmo/features/owner/models/tax_statement.dart';
import 'package:eguardimmo/features/spaces/widgets/reg_widgets.dart';
import 'package:eguardimmo/features/spaces/widgets/space_controls.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/owner_api.dart';
import 'owner_papers_helpers.dart';

Finder _current(String label) => find.descendant(
  of: find.byType(StatusSelect<int>),
  matching: find.text(label),
);

Future<void> _openYears(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Année de revenus'));
  await tester.pumpAndSettle();
}

Future<void> _year(WidgetTester tester, int year) async {
  await _openYears(tester);
  await tester.tap(find.text('Revenus $year').last);
  await tester.pumpAndSettle();
}

Finder _download(String title) => find.byTooltip('Télécharger $title');

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).last,
  );
}

Map<String, Object?> _without(
  Map<String, Object?> body,
  String key,
  Object? value,
) {
  final data = Map<String, Object?>.of(body['data']! as Map<String, Object?>);
  data[key] = value;
  return {'data': data};
}

void main() {
  testWidgets('planche 206 : titre, années, revenu net et KPI', (tester) async {
    final app = await openTax(tester, size: const Size(390, 3600));
    expect(find.text('Fiscalité'), findsOneWidget);
    expect(_current('Revenus 2025'), findsOneWidget);
    await _openYears(tester);
    for (final year in [2025, 2024, 2023]) {
      expect(find.text('Revenus $year'), findsWidgets);
    }
    await tester.tap(find.text('Revenus 2025').last);
    await tester.pumpAndSettle();
    expect(find.text('Revenu foncier net · revenus 2025'), findsOneWidget);
    expect(flatText('7 279 €'), findsNWidgets(3));
    expect(
      find.text('Ligne 263 du formulaire 2044 · Publié le 20 janv. 2026'),
      findsOneWidget,
    );
    expect(find.text('Total des recettes'), findsNWidgets(2));
    expect(flatText('13 680 €'), findsWidgets);
    expect(find.text('Frais, charges et intérêts'), findsOneWidget);
    expect(flatText('6 401 €'), findsWidgets);

    final paths = app.api.calls
        .where((c) => c.method == 'GET')
        .map((c) => c.path);
    expect(
      paths,
      containsAllInOrder([
        '/owner/tax-statements',
        '/owner/tax-statements/$statement2025',
      ]),
    );
    expect(
      paths,
      isNot(contains('/owner/tax-statements/$statement2025Superseded')),
    );
    final list = app.api.calls.firstWhere(
      (c) => c.path == '/owner/tax-statements',
    );
    expect(list.query, {'agency': ownerAgencyId, 'per_page': 100});
  });

  testWidgets('planche 206 : régime d’imposition, le réel est plus favorable', (
    tester,
  ) async {
    await openTax(tester, size: const Size(390, 3600));
    expect(find.text('Régime d’imposition'), findsOneWidget);
    expect(find.text('Micro-foncier'), findsOneWidget);
    expect(flatText('9 576 €'), findsOneWidget);
    expect(find.text('Après abattement de 30 %'), findsOneWidget);
    expect(find.text('Régime réel'), findsOneWidget);
    expect(find.text('Charges déduites'), findsOneWidget);
    expect(find.text('Plus favorable'), findsOneWidget);
    final option = tester.widget<DecoratedBox>(
      find
          .ancestor(
            of: find.text('Plus favorable'),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    expect(
      option.decoration,
      isA<BoxDecoration>().having(
        (d) => d.color,
        'fond teinté',
        const Color(0xFFEDF5F7),
      ),
    );
    expect(
      flat(
        tester
            .widget<Text>(find.textContaining('Le micro-foncier est possible'))
            .data!,
      ),
      'Le micro-foncier est possible jusqu’à 15 000 € de recettes. '
      'Vous choisissez votre régime : l’agence ne le fait pas pour vous.',
    );
  });

  testWidgets(
    'planche 206 : à vérifier reprend les avertissements du serveur',
    (tester) async {
      await openTax(tester, size: const Size(390, 3600));
      expect(find.text('À vérifier'), findsOneWidget);
      expect(
        flat(
          tester
              .widget<Text>(find.textContaining('Des loyers encaissés'))
              .data!,
        ),
        'Des loyers encaissés (7 800 €) relèvent d\'un bail hors location nue '
        '(meublé, mobilité) : ils ne figurent pas sur ce relevé.',
      );
    },
  );

  testWidgets('planche 206 : par bien et détail des lignes', (tester) async {
    await openTax(tester, size: const Size(390, 3600));
    expect(find.text('Par bien'), findsOneWidget);
    expect(find.text('T3 · Limeil-Brévannes'), findsOneWidget);
    expect(flatText('Recettes 9 000 € · Charges 4 436 €'), findsOneWidget);
    expect(flatText('4 564 €'), findsOneWidget);
    expect(find.text('Résultat'), findsNWidgets(3));
    expect(flatText('Recettes 2 880 € · Charges 718 €'), findsOneWidget);
    expect(find.text('Studio · Carrières-sous-Poissy'), findsOneWidget);

    expect(find.text('Détail des lignes'), findsOneWidget);
    for (final code in [
      '211',
      '215',
      '221',
      '222',
      '223',
      '224',
      '227',
      '240',
      '250',
      '261',
      '263',
    ]) {
      expect(find.text(code), findsOneWidget, reason: 'ligne $code');
    }
    for (final code in [
      '212',
      '213',
      '214',
      '224bis',
      '225',
      '226',
      '228',
      '229',
      '230',
    ]) {
      expect(find.text(code), findsNothing, reason: 'ligne $code');
    }
    expect(find.text('Loyers bruts encaissés'), findsOneWidget);
    expect(find.text('Frais d’administration et de gestion'), findsOneWidget);
    expect(
      find.text('Forfait de frais de gestion (20 € par local)'),
      findsOneWidget,
    );
    expect(find.text('Taxes foncières'), findsOneWidget);
    expect(find.text('Intérêts d’emprunt'), findsOneWidget);
    expect(find.text('Total frais, charges et intérêts'), findsOneWidget);
    expect(find.text('Revenu foncier net ou déficit'), findsOneWidget);
    expect(flatText('1 149 €'), findsOneWidget);
    expect(flatText('60 €'), findsOneWidget);
    final total = tester.widget<Text>(flatText('4 261 €'));
    expect(total.style!.fontWeight, FontWeight.w800);
    final simple = tester.widget<Text>(flatText('1 149 €'));
    expect(simple.style!.fontWeight, FontWeight.w700);
    expect(
      find.text(
        'Montants arrondis à l’euro, à reporter sur votre déclaration. '
        'Cette synthèse est une aide au calcul : elle ne remplace pas le conseil '
        'd’un expert-comptable et ne dépose rien auprès de l’administration.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('planche 206 : documents fiscaux et note de publication', (
    tester,
  ) async {
    await openTax(tester, size: const Size(390, 3600));
    expect(find.text('Documents fiscaux'), findsOneWidget);
    expect(find.text('Récapitulatif revenus fonciers 2025'), findsOneWidget);
    expect(
      find.text('Formulaire 2044 · PDF · publié le 20 janv. 2026'),
      findsOneWidget,
    );
    expect(find.textContaining('Relevé de compte mandant'), findsNothing);
    expect(
      find.text(
        'L’agence publie le récapitulatif d’une année après sa clôture, '
        'en début d’année suivante.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('changer d’année : le réel est remplacé par le micro-foncier', (
    tester,
  ) async {
    final app = await openTax(tester, size: const Size(390, 3600));
    await _year(tester, 2024);
    expect(find.text('Revenu foncier net · revenus 2024'), findsOneWidget);
    expect(flatText('8 660 €'), findsNWidgets(4));
    expect(flatText('6 300 €'), findsOneWidget);
    expect(find.text('Plus favorable'), findsOneWidget);
    expect(find.text('À vérifier'), findsNothing);
    expect(find.text('Récapitulatif revenus fonciers 2024'), findsOneWidget);
    final plusFavorable = tester.getCenter(find.text('Plus favorable'));
    expect(plusFavorable.dx, lessThan(195));
    expect(
      app.api.calls.where(
        (c) => c.path == '/owner/tax-statements/$statement2024',
      ),
      hasLength(1),
    );
  });

  testWidgets('déficit : montant négatif en rouge, signe moins typographique', (
    tester,
  ) async {
    await openTax(tester, size: const Size(390, 3600));
    await _year(tester, 2023);
    final net = tester.widget<Text>(flatText('−1 220 €').first);
    expect(net.style!.color, const Color(0xFFB42318));
    expect(find.text('Plus favorable'), findsOneWidget);
    expect(flatText('0 €'), findsWidgets);
  });

  testWidgets(
    'téléchargement du PDF : octets remis au partage, message final',
    (tester) async {
      final app = await openTax(tester, size: const Size(390, 3600));
      await tester.tap(_download('Récapitulatif revenus fonciers 2025'));
      await tester.pump();
      await tester.pump();
      final call = app.api.calls.singleWhere((c) => c.method == 'DOWNLOAD');
      expect(call.path, '/owner/tax-statements/$statement2025/pdf');
      expect(call.body, {'application/pdf'});
      expect(
        app.sharer.shared.single.fileName,
        'Recapitulatif-revenus-fonciers-2025.pdf',
      );
      expect(app.sharer.shared.single.mimeType, 'application/pdf');
      expect(app.sharer.shared.single.bytes, pdfBytes);
      expect(find.text('Récapitulatif téléchargé en PDF'), findsOneWidget);
    },
  );

  testWidgets('téléchargement refusé : message du serveur, rien de partagé', (
    tester,
  ) async {
    final app = await openTax(
      tester,
      size: const Size(390, 3600),
      handler: (call) => call.method == 'DOWNLOAD'
          ? problem(404, 'tax_summary_not_found', 'Récapitulatif introuvable.')
          : papersApi(call),
    );
    await tester.tap(_download('Récapitulatif revenus fonciers 2025'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Récapitulatif introuvable.'), findsOneWidget);
    expect(find.text('Récapitulatif téléchargé en PDF'), findsNothing);
    expect(app.sharer.shared, isEmpty);
  });

  testWidgets('sans PDF publié : la section documents fiscaux disparaît', (
    tester,
  ) async {
    await openTax(
      tester,
      size: const Size(390, 3600),
      handler: (call) =>
          call.method == 'GET' &&
              call.path == '/owner/tax-statements/$statement2025'
          ? _without(apiObject('owner/tax_statement_2025'), 'has_pdf', false)
          : papersApi(call),
    );
    expect(find.text('Documents fiscaux'), findsNothing);
    expect(find.text('Détail des lignes'), findsOneWidget);
  });

  testWidgets('aucun récapitulatif publié : état vide', (tester) async {
    await openTax(
      tester,
      handler: (call) =>
          call.method == 'GET' && call.path == '/owner/tax-statements'
          ? {
              'data': <Object?>[],
              'meta': {'next_cursor': null, 'per_page': 100},
            }
          : papersApi(call),
    );
    expect(find.text('Aucun récapitulatif publié'), findsOneWidget);
    expect(
      find.text(
        'L’agence publie le récapitulatif d’une année après sa clôture, '
        'en début d’année suivante.',
      ),
      findsOneWidget,
    );
    expect(find.byType(StatusSelect<int>), findsNothing);
  });

  testWidgets('échec réseau : message et Réessayer', (tester) async {
    var failing = true;
    await openTax(
      tester,
      handler: failingFirst(papersApi, failing: () => failing),
    );
    expect(find.textContaining('Connexion impossible'), findsOneWidget);
    expect(find.text('Revenu foncier net · revenus 2025'), findsNothing);

    failing = false;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Revenu foncier net · revenus 2025'), findsOneWidget);
  });

  testWidgets('échec du détail d’une année : Réessayer garde l’année choisie', (
    tester,
  ) async {
    var failing = false;
    await openTax(
      tester,
      size: const Size(390, 3600),
      handler: (call) =>
          failing && call.path == '/owner/tax-statements/$statement2024'
          ? networkFailure()
          : papersApi(call),
    );
    failing = true;
    await _year(tester, 2024);
    expect(find.textContaining('Connexion impossible'), findsOneWidget);
    expect(_current('Revenus 2024'), findsOneWidget);

    failing = false;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Revenu foncier net · revenus 2024'), findsOneWidget);
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
    testWidgets('aucun débordement à ${width.toInt()} px, texte ×$scale', (
      tester,
    ) async {
      await openTax(tester, size: Size(width, 900), textScale: scale);
      for (final title in [
        'Par bien',
        'Détail des lignes',
        'Documents fiscaux',
      ]) {
        await _scrollTo(tester, find.text(title));
        if (title == 'Détail des lignes') {
          expect(find.byType(RegGroup), findsWidgets);
        }
      }
      expect(tester.takeException(), isNull);
    });
  }

  test('modèle : le revenu net lu sur la ligne 263 arrondie du serveur', () {
    final statement = TaxStatement.fromJson(
      apiObject('owner/tax_statement_2025')['data']! as Map<String, Object?>,
    );
    expect(statement.totalOf('263')!.minor, 727900);
    expect(statement.micro.microIsBetter, isFalse);
    expect(statement.properties, hasLength(3));
    expect(statement.warnings, hasLength(1));
  });
}
