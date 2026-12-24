import 'dart:typed_data';

import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/owner/models/owner_document.dart';
import 'package:eguardimmo/features/owner/models/tax_statement.dart';
import 'package:eguardimmo/features/owner/services/owner_papers_service.dart';
import 'package:eguardimmo/features/owner/viewmodels/owner_documents_viewmodel.dart';
import 'package:eguardimmo/features/owner/viewmodels/owner_tax_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/owner_api.dart';
import 'owner_papers_helpers.dart';

OwnerPaperDocumentsViewModel _documents(
  FakeApiClient api,
  FakeFileSharer sharer,
) => OwnerPaperDocumentsViewModel(
  OwnerPapersService(api),
  ownerAgencyId,
  sharer: sharer,
);

OwnerTaxViewModel _tax(FakeApiClient api, FakeFileSharer sharer) =>
    OwnerTaxViewModel(OwnerPapersService(api), ownerAgencyId, sharer: sharer);

void main() {
  group('Documents', () {
    test(
      'chargement : Idle, Loading puis Loaded, agence et pagination',
      () async {
        final api = FakeApiClient(papersApi);
        final viewModel = _documents(api, FakeFileSharer());
        final seen = <Type>[];
        viewModel.addListener(() => seen.add(viewModel.state.runtimeType));
        expect(viewModel.state, isA<Idle<List<OwnerDocument>>>());

        await viewModel.load();
        expect(seen, [
          Loading<List<OwnerDocument>>,
          Loaded<List<OwnerDocument>>,
        ]);
        expect(api.calls.single.path, '/owner/documents');
        expect(api.calls.single.query, {
          'agency': ownerAgencyId,
          'per_page': 100,
        });
        expect(viewModel.visible, hasLength(6));
      },
    );

    test('catégories : mandat et avenant ensemble, le reste à part', () async {
      final viewModel = _documents(FakeApiClient(papersApi), FakeFileSharer());
      await viewModel.load();
      final byCategory = {
        for (final document in viewModel.visible)
          document.title: document.category,
      };
      expect(
        byCategory['Mandat de gestion M-2025-0003.pdf'],
        DocumentCategory.mandate,
      );
      expect(
        byCategory['Avenant n° 1 au mandat M-2025-0003.pdf'],
        DocumentCategory.mandate,
      );
      expect(
        byCategory['DPE · T3 Limeil-Brévannes.pdf'],
        DocumentCategory.diagnostics,
      );
      expect(
        byCategory['Attestation assurance PNO 2026.pdf'],
        DocumentCategory.insurance,
      );
      expect(byCategory['Autre document'], DocumentCategory.other);
    });

    test('filtre : catégorie et recherche se combinent', () async {
      final viewModel = _documents(FakeApiClient(papersApi), FakeFileSharer());
      await viewModel.load();
      viewModel.setCategory(DocumentCategory.diagnostics);
      expect(viewModel.visible, hasLength(2));
      viewModel.setQuery('  ÉLECTRICITÉ ');
      expect(
        viewModel.visible.single.title,
        'Diagnostic électricité · Studio Poissy.pdf',
      );
      viewModel.setQuery('mandat');
      expect(viewModel.visible, isEmpty);
      viewModel.setCategory(null);
      expect(viewModel.visible, hasLength(2));
    });

    test('échec réseau : Failed puis reprise sans filtre perdu', () async {
      var failing = true;
      final viewModel = _documents(
        FakeApiClient(failingFirst(papersApi, failing: () => failing)),
        FakeFileSharer(),
      );
      viewModel.setQuery('dpe');
      await viewModel.load();
      expect(viewModel.state, isA<Failed<List<OwnerDocument>>>());
      expect(viewModel.visible, isEmpty);
      failing = false;
      await viewModel.load();
      expect(viewModel.visible, hasLength(1));
    });

    test(
      'téléchargement : un seul à la fois, état occupé puis libéré',
      () async {
        final api = FakeApiClient(papersApi);
        final sharer = FakeFileSharer();
        final viewModel = _documents(api, sharer);
        await viewModel.load();
        final insurance = viewModel.visible.singleWhere(
          (d) => d.id == insuranceDocument,
        );
        final busyStates = <bool>[];
        viewModel.addListener(
          () => busyStates.add(viewModel.isBusy(insuranceDocument)),
        );

        final failure = await viewModel.downloadDocument(insurance);
        expect(failure, isNull);
        expect(busyStates, [true, false]);
        expect(viewModel.downloading, isFalse);
        expect(sharer.shared.single.bytes, isA<Uint8List>());
      },
    );

    test(
      'téléchargement sans type de fichier : message, aucune requête',
      () async {
        final api = FakeApiClient(papersApi);
        final viewModel = _documents(api, FakeFileSharer());
        await viewModel.load();
        final unnamed = viewModel.visible.singleWhere(
          (d) => d.id == unnamedDocument,
        );
        final failure = await viewModel.downloadDocument(unnamed);
        expect(
          failure,
          'Ce document ne peut pas être ouvert dans l’application.',
        );
        expect(api.calls.where((c) => c.method == 'DOWNLOAD'), isEmpty);
      },
    );

    test('identifiant de pièce invalide : jamais dans un chemin', () async {
      final api = FakeApiClient(papersApi);
      final viewModel = _documents(api, FakeFileSharer());
      const forged = OwnerDocument(
        id: '../../admin',
        kind: 'mandate',
        byAgency: true,
        agencyName: 'Agence',
        mimeType: 'application/pdf',
      );
      final failure = await viewModel.downloadDocument(forged);
      expect(failure, isNotNull);
      expect(api.calls, isEmpty);
    });
  });

  group('Fiscalité', () {
    test('années décroissantes, relevé publié préféré au remplacé', () async {
      final api = FakeApiClient(papersApi);
      final viewModel = _tax(api, FakeFileSharer());
      await viewModel.load();
      final overview = viewModel.state.dataOrNull!;
      expect(overview.years, [2025, 2024, 2023]);
      expect(viewModel.year, 2025);
      expect(overview.statement!.summary.id, statement2025);
      expect(api.calls.map((c) => c.path), [
        '/owner/tax-statements',
        '/owner/tax-statements/$statement2025',
      ]);
    });

    test('changer d’année charge le relevé de cette année seulement', () async {
      final api = FakeApiClient(papersApi);
      final viewModel = _tax(api, FakeFileSharer());
      await viewModel.load();
      await viewModel.selectYear(2024);
      expect(viewModel.year, 2024);
      expect(viewModel.state.dataOrNull!.statement!.incomeYear, 2024);
      expect(api.calls.last.path, '/owner/tax-statements/$statement2024');
      final calls = api.calls.length;
      await viewModel.selectYear(2024);
      expect(api.calls, hasLength(calls));
    });

    test('aucun récapitulatif : état vide, pas de détail demandé', () async {
      final api = FakeApiClient(
        (call) => call.path == '/owner/tax-statements'
            ? {
                'data': <Object?>[],
                'meta': {'next_cursor': null, 'per_page': 100},
              }
            : papersApi(call),
      );
      final viewModel = _tax(api, FakeFileSharer());
      await viewModel.load();
      expect(viewModel.state.dataOrNull!.statement, isNull);
      expect(viewModel.years, isEmpty);
      expect(api.calls, hasLength(1));
    });

    test('échec du détail : Failed, l’année choisie est conservée', () async {
      var failing = false;
      final viewModel = _tax(
        FakeApiClient(
          (call) =>
              failing && call.path == '/owner/tax-statements/$statement2024'
              ? networkFailure()
              : papersApi(call),
        ),
        FakeFileSharer(),
      );
      await viewModel.load();
      failing = true;
      await viewModel.selectYear(2024);
      expect(viewModel.state, isA<Failed<TaxOverview>>());
      expect(viewModel.years, [2025, 2024, 2023]);
      failing = false;
      await viewModel.load();
      expect(viewModel.state.dataOrNull!.statement!.incomeYear, 2024);
    });

    test('PDF : route du relevé, type PDF seul, nom du fichier', () async {
      final api = FakeApiClient(papersApi);
      final sharer = FakeFileSharer();
      final viewModel = _tax(api, sharer);
      await viewModel.load();
      final failure = await viewModel.downloadPdf(
        viewModel.state.dataOrNull!.statement!,
      );
      expect(failure, isNull);
      final call = api.calls.last;
      expect(call.path, '/owner/tax-statements/$statement2025/pdf');
      expect(call.body, {'application/pdf'});
      expect(
        sharer.shared.single.fileName,
        'Recapitulatif-revenus-fonciers-2025.pdf',
      );
    });

    test('PDF refusé : le message du serveur est rendu', () async {
      final viewModel = _tax(
        FakeApiClient(
          (call) => call.method == 'DOWNLOAD'
              ? problem(
                  404,
                  'tax_summary_not_found',
                  'Récapitulatif introuvable.',
                )
              : papersApi(call),
        ),
        FakeFileSharer(),
      );
      await viewModel.load();
      expect(
        await viewModel.downloadPdf(viewModel.state.dataOrNull!.statement!),
        'Récapitulatif introuvable.',
      );
    });
  });

  group('Modèles', () {
    test('liste fiscale : totaux publics et statut', () {
      final list = apiObject('owner/tax_statements')['data']! as List<Object?>;
      final first = TaxStatementSummary.fromJson(
        list.first! as Map<String, Object?>,
      );
      expect(first.incomeYear, 2025);
      expect(first.isCurrent, isTrue);
      expect(first.hasPdf, isTrue);
      final old = TaxStatementSummary.fromJson(
        list[1]! as Map<String, Object?>,
      );
      expect(old.isCurrent, isFalse);
    });

    test('relevé 2025 : micro, avertissement et lignes du bien', () {
      final statement = TaxStatement.fromJson(
        apiObject('owner/tax_statement_2025')['data']! as Map<String, Object?>,
      );
      expect(statement.micro.allowanceBp, 3000);
      expect(statement.micro.baseAfterAllowance.minor, 957600);
      expect(statement.micro.realBase.minor, 727900);
      expect(statement.micro.threshold.minor, 1500000);
      expect(statement.micro.realIsBetter, isTrue);
      expect(statement.properties.first.amountOf('263')!.minor, 456400);
      expect(statement.properties.first.amountOf('999'), isNull);
      expect(statement.totals.where((l) => l.isTotal).map((l) => l.code), [
        '215',
        '240',
        '261',
        '263',
      ]);
    });

    test('réponse mal formée : erreur explicite, pas de valeur par défaut', () {
      expect(
        () => TaxStatement.fromJson(<String, Object?>{'id': 'x'}),
        throwsFormatException,
      );
    });
  });
}
