import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/utils/json_reader.dart';
import 'package:eguardimmo/features/agency/campaigns/models/campaign.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import '../money/select_helper.dart';
import 'campaigns_backend.dart';
import 'campaigns_harness.dart';

Campaign _draft() =>
    Campaign.fromJson(Json.data(apiFixture('campaigns/draft'), 'brouillon'));

Future<void> _reveal(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

Future<Harness> _openNew(
  WidgetTester tester,
  CampaignsBackend backend, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) => pumpCampaigns(
  tester,
  handler: backend.handle,
  location: RouteName.agencyNewCampaign,
  size: size,
  textScale: textScale,
);

Finder get _subject => find.byType(TextFormField).at(0);
Finder get _body => find.byType(TextFormField).at(1);

Future<void> _save(
  WidgetTester tester, [
  String label = 'Enregistrer le brouillon',
]) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Iterable<RecordedCall> _writes(CampaignsBackend backend, String method) =>
    backend.log.where((c) => c.method == method);

void main() {
  testWidgets('une diffusion se crée depuis la liste puis s’ouvre', (
    tester,
  ) async {
    final backend = CampaignsBackend();
    final harness = await pumpCampaigns(tester, handler: backend.handle);
    await tester.tap(find.text('Nouvelle diffusion'));
    await tester.pumpAndSettle();
    expect(harness.router.current.name, RouteName.agencyNewCampaign);
    await tester.enterText(_subject, 'Annonce travaux');
    await tester.enterText(_body, 'Bonjour ');
    await _reveal(tester, find.text('{{ Prénom }}'));
    await tester.tap(find.text('{{ Prénom }}'));
    await tester.pumpAndSettle();
    await _reveal(tester, find.text('Résidence Exemple · 12'));
    await tester.tap(find.text('Résidence Exemple · 12'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        '12 destinataires environ, dont 1 sans adresse e-mail (ignorés à l’envoi).',
      ),
      findsOneWidget,
    );
    await _save(tester);
    final post = backend.log.singleWhere(
      (c) => c.method == 'POST' && c.path == campaignsPath,
    );
    expect(post.body, {
      'subject': 'Annonce travaux',
      'body': 'Bonjour {{ Prénom }}',
      'audience': 'tenants',
      'building_ids': [buildingId],
      'copy_to_history': true,
    });
    expect(harness.router.current.name, RouteName.agencyCampaign);
    expect(find.text('Nouvelle annonce'), findsOneWidget);
  });

  testWidgets('les champs de fusion suivent l’audience choisie', (
    tester,
  ) async {
    await _openNew(tester, CampaignsBackend());
    await _reveal(tester, find.text('{{ Échéance }}'));
    expect(find.text('{{ Bien }}'), findsOneWidget);
    await choose(tester, 'Audience', 'Mandants');
    expect(find.text('{{ Mandat }}'), findsOneWidget);
    expect(find.text('{{ Échéance }}'), findsNothing);
    expect(find.text('Immeubles'), findsNothing);
  });

  testWidgets('sans mandants, l’audience mandants n’est pas proposée', (
    tester,
  ) async {
    final backend = CampaignsBackend(
      audiences: 'campaigns/audiences_tenants_only',
    );
    await _openNew(tester, backend);
    await _reveal(tester, find.text('Locataires'));
    await openSelector(tester, 'Audience');
    expect(find.text('Mandants'), findsNothing);
  });

  testWidgets('un objet vide est refusé sans appel serveur', (tester) async {
    final backend = CampaignsBackend();
    await _openNew(tester, backend);
    await _save(tester);
    expect(find.text('Objet obligatoire'), findsOneWidget);
    expect(_writes(backend, 'POST'), isEmpty);
  });

  testWidgets('une erreur 422 s’affiche sous le champ concerné', (
    tester,
  ) async {
    final backend = CampaignsBackend()
      ..createErrors = {
        'body': ['Champ de fusion inconnu : Foo'],
      };
    final harness = await _openNew(tester, backend);
    await tester.enterText(_subject, 'Annonce');
    await tester.enterText(_body, 'Bonjour {{ Foo }}');
    await _save(tester);
    expect(find.text('Champ de fusion inconnu : Foo'), findsOneWidget);
    expect(harness.router.current.name, RouteName.agencyNewCampaign);
  });

  testWidgets('une formule sans diffusions affiche une offre sans promesse', (
    tester,
  ) async {
    final backend = CampaignsBackend()..plan = false;
    await _openNew(tester, backend);
    await tester.enterText(_subject, 'Annonce');
    await _save(tester);
    expect(find.text('Diffusions non incluses'), findsOneWidget);
    expect(find.textContaining('formule'), findsWidgets);
    expect(find.textContaining('bientôt'), findsNothing);
    expect(find.textContaining('site'), findsNothing);
    await tester.tap(find.text('Compris'));
    await tester.pumpAndSettle();
    expect(find.text('Diffusions non incluses'), findsNothing);
  });

  testWidgets('la modification envoie la version lue', (tester) async {
    final backend = CampaignsBackend();
    await pumpCampaigns(
      tester,
      handler: backend.handle,
      location: RouteName.agencyNewCampaign,
      arguments: ItemArgs<Campaign>(_draft()),
    );
    expect(find.text('Modifier la diffusion'), findsOneWidget);
    await tester.enterText(_subject, 'Coupure d\'eau mercredi');
    await _save(tester, 'Enregistrer les modifications');
    final patch = backend.log.singleWhere((c) => c.method == 'PATCH');
    expect(patch.path, '$campaignsPath/$draftId');
    expect((patch.body! as Map<String, Object?>)['lock_version'], 1);
    expect(
      (patch.body! as Map<String, Object?>)['subject'],
      'Coupure d\'eau mercredi',
    );
    expect(find.text('Brouillon enregistré.'), findsOneWidget);
  });

  testWidgets(
    'un conflit de version recharge la diffusion puis permet de réenregistrer',
    (tester) async {
      final backend = CampaignsBackend()..conflictOnce = true;
      await pumpCampaigns(
        tester,
        handler: backend.handle,
        location: RouteName.agencyNewCampaign,
        arguments: ItemArgs<Campaign>(_draft()),
      );
      await tester.enterText(_subject, 'Ma version');
      await _save(tester, 'Enregistrer les modifications');
      expect(find.textContaining('modifiée entre-temps'), findsOneWidget);
      expect(
        backend.log.any(
          (c) => c.method == 'GET' && c.path == '$campaignsPath/$draftId',
        ),
        isTrue,
      );
      expect(find.text('Coupure d\'eau mercredi'), findsOneWidget);
      await _save(tester, 'Enregistrer les modifications');
      final patches = backend.log.where((c) => c.method == 'PATCH').toList();
      expect(patches, hasLength(2));
      expect((patches.last.body! as Map<String, Object?>)['lock_version'], 2);
    },
  );

  testWidgets('à 320 px le formulaire ne déborde pas', (tester) async {
    await _openNew(
      tester,
      CampaignsBackend(),
      size: const Size(320, 640),
      textScale: 1.3,
    );
    await _reveal(tester, find.text('Annonce dans l’application'));
    expect(tester.takeException(), isNull);
    final save = find.widgetWithText(FilledButton, 'Enregistrer le brouillon');
    expect(tester.getSize(save).height, lessThanOrEqualTo(40));
  });
}
