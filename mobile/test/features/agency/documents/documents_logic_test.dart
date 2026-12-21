import 'dart:typed_data';

import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/features/agency/documents/models/deposit_models.dart';
import 'package:eguardimmo/features/agency/documents/models/document_file_rules.dart';
import 'package:eguardimmo/features/agency/documents/models/document_kinds.dart';
import 'package:eguardimmo/features/agency/documents/models/documents_access.dart';
import 'package:eguardimmo/features/agency/documents/models/documents_overview.dart';
import 'package:eguardimmo/features/agency/documents/models/library_document.dart';
import 'package:eguardimmo/features/agency/documents/services/agency_documents_service.dart';
import 'package:eguardimmo/features/agency/documents/services/subject_search_service.dart';
import 'package:eguardimmo/features/agency/documents/viewmodels/deposit_viewmodel.dart';
import 'package:eguardimmo/features/agency/documents/viewmodels/document_viewmodel.dart';
import 'package:eguardimmo/features/agency/documents/viewmodels/folders_viewmodel.dart';
import 'package:eguardimmo/features/agency/documents/viewmodels/library_viewmodel.dart';
import 'package:eguardimmo/features/agency/documents/viewmodels/subject_search_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/fakes.dart';
import 'support/documents_api.dart';

Uint8List _jpeg() => Uint8List.fromList([
  0xFF,
  0xD8,
  0xFF,
  0xC0,
  0,
  17,
  8,
  0,
  4,
  0,
  4,
  3,
  1,
  0x22,
  0,
  2,
  0x11,
  1,
  3,
  0x11,
  1,
]);

({AgencyDocumentsService service, DocumentsApi server, FakeApiClient client})
_setup() {
  final server = DocumentsApi();
  final client = FakeApiClient(server.call);
  return (
    service: AgencyDocumentsService(client),
    server: server,
    client: client,
  );
}

void main() {
  group('modèles', () {
    test('un document de bibliothèque lit la ressource exacte', () {
      final document = fixtureDocument(0);
      expect(document.id, firstDocumentId);
      expect(document.kind, LibraryKind.diagnostic);
      expect(document.archived, isFalse);
      expect(document.lockVersion, 1);
      expect(document.file.name, 'Diagnostic électricité.pdf');
      expect(document.file.sizeBytes, 245760);
      expect(document.file.isPdf, isTrue);
      expect(document.file.scanStatus, ScanStatus.clean);
      expect(document.subject?.type, SubjectType.unit);
      expect(document.subject?.id, unitId);
      expect(document.file.retentionUntil, isNotNull);
      expect(document.description, 'Valable pour le lot LOT-28755');
    });

    test(
      'états d’analyse : seul « sain » est lisible, indisponible ≠ infecté',
      () {
        expect(
          [for (var i = 0; i < 4; i++) fixtureDocument(i).file.scanStatus],
          [
            ScanStatus.clean,
            ScanStatus.pending,
            ScanStatus.unverifiable,
            ScanStatus.infected,
          ],
        );
        expect(ScanStatus.clean.readable, isTrue);
        expect(ScanStatus.pending.readable, isFalse);
        expect(ScanStatus.unverifiable.readable, isFalse);
        expect(ScanStatus.infected.readable, isFalse);
      },
    );

    test('document archivé et sans rattachement', () {
      expect(fixtureDocument(0, fixture: 'library_archived').archived, isTrue);
      expect(fixtureDocument(1).subject, isNull);
      expect(fixtureDocument(1).file.isImage, isTrue);
    });

    test('nature inconnue : lecture refusée plutôt que devinée', () {
      expect(() => LibraryKind.parse('inconnue'), throwsFormatException);
      expect(LibraryKind.mandate.requiredSubject, SubjectType.mandate);
      expect(LibraryKind.lease.requiredSubject, SubjectType.lease);
      expect(LibraryKind.diagnostic.requiredSubject, isNull);
    });

    test('registre : compteurs et libellés des rattachements', () {
      final overview = DocumentsOverview.fromJson(
        documentsFixture('register')! as Map<String, Object?>,
      );
      expect(overview.active, 5);
      expect(overview.archived, 1);
      expect(
        overview.labelOf(const DocumentSubject(typeKey: 'unit', id: unitId)),
        'Résidence Roy · LOT-28755',
      );
      expect(
        overview.labelOf(const DocumentSubject(typeKey: 'unit', id: leaseId)),
        isNull,
      );
    });

    test(
      'droits : écriture pour le gestionnaire, lecture pour le comptable',
      () async {
        Future<DocumentsAccess> read(String fixture) async {
          final server = DocumentsApi()..roles = fixture;
          return AgencyDocumentsService(FakeApiClient(server.call))
              .access(agencyOrgId);
        }

        expect((await read('agency/roles_manager')).write, isTrue);
        expect((await read('agency/roles_accountant')).write, isFalse);
      },
    );
  });

  group('règles de fichier', () {
    test('format reconnu par les octets, pas par le nom', () {
      expect(DocumentFileRules.formatOf(pdfBytes()), DocumentFormat.pdf);
      expect(DocumentFileRules.formatOf(tinyPng), DocumentFormat.png);
      expect(DocumentFileRules.formatOf(_jpeg()), DocumentFormat.jpeg);
      expect(
        DocumentFileRules.formatOf(
          Uint8List.fromList('<?php echo 1;'.codeUnits),
        ),
        isNull,
      );
    });

    test('vide, trop gros, format refusé', () {
      expect(DocumentFileRules.problem(Uint8List(0)), DocumentFileRules.empty);
      final big = pdfBytes(DocumentFileRules.maxBytes + 1);
      expect(
        DocumentFileRules.problem(big),
        contains('la taille maximale est de 10 Mo'),
      );
      expect(
        DocumentFileRules.problem(Uint8List.fromList(List.filled(32, 7))),
        DocumentFileRules.unsupported,
      );
      expect(
        DocumentFileRules.problem(pdfBytes(DocumentFileRules.maxBytes)),
        isNull,
      );
    });

    test('le nom envoyé porte l’extension du contenu réel', () {
      expect(
        DocumentFileRules.nameWithExtension('scan.png', DocumentFormat.pdf),
        'scan.pdf',
      );
      expect(
        DocumentFileRules.nameWithExtension('photo.JPEG', DocumentFormat.jpeg),
        'photo.JPEG',
      );
      expect(
        DocumentFileRules.nameWithExtension(
          'sans_extension',
          DocumentFormat.png,
        ),
        'sans_extension.png',
      );
    });
  });

  group('service', () {
    test(
      'liste : curseur, archivés et sujet envoyés tels que l’API les lit',
      () async {
        final (:service, :server, client: _) = _setup();
        await service.library(agencyOrgId);
        await service.library(
          agencyOrgId,
          cursor: 'abc',
          archived: true,
          subject: const DocumentSubject(typeKey: 'unit', id: unitId),
        );
        expect(server.libraryQueries.first, {'per_page': 100});
        expect(server.libraryQueries.last, {
          'per_page': 100,
          'archived': 1,
          'subject_type': 'unit',
          'subject_id': unitId,
          'cursor': 'abc',
        });
      },
    );

    test(
      'balayage : s’arrête au dernier curseur, signale le plafond',
      () async {
        final (:service, server: _, client: _) = _setup();
        final sweep = await service.activeDocuments(agencyOrgId);
        expect(sweep.items, hasLength(5));
        expect(sweep.truncated, isFalse);

        final endless = FakeApiClient(
          (call) => documentsFixture('library_page'),
        );
        final partial = await AgencyDocumentsService(endless)
            .activeDocuments(agencyOrgId);
        expect(partial.truncated, isTrue);
        expect(endless.calls, hasLength(10));
      },
    );

    test('archivage : POST puis DELETE sur la même route, sans clé d’idempotence', () async {
      final (:service, :server, client: _) = _setup();
      final archived = await service.archive(agencyOrgId, firstDocumentId);
      final restored = await service.restore(agencyOrgId, firstDocumentId);
      expect(archived.archived, isTrue);
      expect(restored.archived, isFalse);
      expect(
        [for (final w in server.writes) '${w.method} ${w.path}'],
        [
          'POST /org/$agencyOrgId/documents/library/$firstDocumentId/archive',
          'DELETE /org/$agencyOrgId/documents/library/$firstDocumentId/archive',
        ],
      );
    });

    test('dépôt : multipart avec champs obligatoires et facultatifs', () async {
      final (:service, :server, client: _) = _setup();
      await service.deposit(
        agencyOrgId,
        DepositCommand(
          bytes: pdfBytes(),
          fileName: 'a.pdf',
          format: DocumentFormat.pdf,
          kind: LibraryKind.lease,
          subject: const DocumentSubject(typeKey: 'lease', id: leaseId),
          displayName: '',
          description: 'Bail signé',
          retentionUntil: DateTime(2030, 1, 5),
        ),
      );
      final form = server.lastUpload!;
      final fields = {for (final f in form.fields) f.key: f.value};
      expect(fields, {
        'kind': 'lease',
        'subject_type': 'lease',
        'subject_id': leaseId,
        'description': 'Bail signé',
        'retention_until': '2030-01-05',
      });
      expect(form.files.single.value.length, 2048);
    });

    test('route de téléchargement', () {
      expect(
        AgencyDocumentsService.downloadPath(agencyOrgId, firstFileId),
        '/org/$agencyOrgId/documents/files/$firstFileId/download',
      );
    });
  });

  group('viewmodels', () {
    test(
      'bibliothèque : chargement, page suivante dédoublonnée, archivés',
      () async {
        final (:service, :server, client: _) = _setup();
        server.librarySecond = {
          ...documentsFixture('library_page_2')! as Map<String, Object?>,
          'data':
              [...(documentsFixture('library_page')! as Map)['data'] as List]
                  .take(1)
                  .toList()
                ..addAll(
                  (documentsFixture('library_page_2')! as Map)['data'] as List,
                ),
        };
        final viewModel = LibraryViewModel(service, agencyOrgId);
        await viewModel.load();
        expect(viewModel.items, hasLength(4));
        expect(viewModel.hasMore, isTrue);
        await viewModel.loadMore();
        expect(viewModel.items, hasLength(5));
        expect(viewModel.hasMore, isFalse);
        expect(viewModel.loadMoreError, isNull);
        await viewModel.showArchived(true);
        expect(viewModel.items.single.archived, isTrue);
        viewModel.dispose();
      },
    );

    test(
      'bibliothèque : échec de la page suivante conservé, liste intacte',
      () async {
        final (:service, :server, client: _) = _setup();
        final viewModel = LibraryViewModel(service, agencyOrgId);
        await viewModel.load();
        server.librarySecond = networkFailure();
        await viewModel.loadMore();
        expect(viewModel.items, hasLength(4));
        expect(viewModel.loadMoreError, isNotNull);
        viewModel.dispose();
      },
    );

    test(
      'fiche : archivage puis restauration renvoient l’état du serveur',
      () async {
        final (:service, :server, client: _) = _setup();
        final viewModel = DocumentViewModel(
          service,
          agencyOrgId,
          fixtureDocument(0),
        );
        expect(await viewModel.archive(), isA<WriteDone>());
        expect(viewModel.document.archived, isTrue);
        expect(viewModel.changed, isTrue);
        expect(await viewModel.restore(), isA<WriteDone>());
        expect(viewModel.document.archived, isFalse);

        server.archiveResult = documentsProblem('problem_role_forbidden', 403);
        final refused = await viewModel.archive();
        expect(refused, isA<WriteRefused>());
        expect(viewModel.document.archived, isFalse);
        viewModel.dispose();
      },
    );

    test(
      'dossiers : regroupement, compteurs, dernier dépôt, non rattachés',
      () async {
        final (:service, server: _, client: _) = _setup();
        final sweep = await service.activeDocuments(agencyOrgId);
        final overview = DocumentsOverview.fromJson(
          documentsFixture('register')! as Map<String, Object?>,
        );
        final data = FoldersViewModel.group(sweep, overview);
        expect(data.groups, hasLength(4));
        expect(data.unattached, 1);
        expect(data.total, 5);
        expect(data.labelsAvailable, isTrue);
        final unit = data.groups.firstWhere((g) => g.subject.typeKey == 'unit');
        expect(unit.title, 'Résidence Roy · LOT-28755');
        expect(unit.count, 1);

        final blind = FoldersViewModel.group(sweep, null);
        expect(blind.labelsAvailable, isFalse);
        expect(
          blind.groups.map((g) => g.title),
          everyElement(endsWith('nom indisponible')),
        );
      },
    );

    test(
      'dépôt : validation locale puis envoi unique malgré un double appel',
      () async {
        final (:service, :server, client: _) = _setup();
        final viewModel = DepositViewModel(service, agencyOrgId);
        final today = DateTime(2026, 12, 21);
        expect(
          await viewModel.submit(name: '', description: '', today: today),
          isNull,
        );
        expect(viewModel.formError, 'Choisissez le fichier à déposer.');

        viewModel.attach(PickedDocument(bytes: pdfBytes(), name: 'a.pdf'));
        viewModel.setKind(LibraryKind.mandate);
        await viewModel.submit(name: '', description: '', today: today);
        expect(viewModel.formError, contains('mandat'));
        expect(server.writes, isEmpty);

        viewModel.setKind(LibraryKind.other);
        viewModel.setRetention(DateTime(2026, 12, 21));
        await viewModel.submit(name: '', description: '', today: today);
        expect(server.writes, isEmpty);
        viewModel.setRetention(null);

        final first = viewModel.submit(
          name: 'Nom',
          description: '',
          today: today,
        );
        final second = viewModel.submit(
          name: 'Nom',
          description: '',
          today: today,
        );
        expect(await second, isNull);
        expect(await first, isNotNull);
        expect(server.writes, hasLength(1));
        viewModel.dispose();
      },
    );

    test('dépôt : fichier refusé, puis remplacé par un fichier valide', () {
      final (:service, server: _, client: _) = _setup();
      final viewModel = DepositViewModel(service, agencyOrgId);
      viewModel.attach(
        PickedDocument(bytes: Uint8List.fromList('x'.codeUnits), name: 'x.pdf'),
      );
      expect(viewModel.file, isNull);
      expect(viewModel.fileError, DocumentFileRules.unsupported);
      viewModel.attach(PickedDocument(bytes: pdfBytes(), name: 'ok.pdf'));
      expect(viewModel.file?.name, 'ok.pdf');
      expect(viewModel.fileError, isNull);
      viewModel.dispose();
    });

    test('dépôt : 5xx incertain annoncé, brouillon conservé', () async {
      final (:service, :server, client: _) = _setup();
      server.uploadResult = problem(500, 'server_error', 'Panne');
      final viewModel = DepositViewModel(service, agencyOrgId)
        ..attach(PickedDocument(bytes: pdfBytes(), name: 'a.pdf'));
      expect(
        await viewModel.submit(
          name: '',
          description: '',
          today: DateTime(2026, 12, 21),
        ),
        isNull,
      );
      expect(viewModel.formError, contains('peut-être abouti'));
      expect(viewModel.file, isNotNull);
      viewModel.dispose();
    });

    test(
      'recherche de rattachement : un type à la fois, saisie temporisée',
      () async {
        final (:service, :server, client: _) = _setup();
        final viewModel = SubjectSearchViewModel(
          SubjectSearchService(FakeApiClient(server.call)),
          agencyOrgId,
          SubjectType.unit,
          debounce: const Duration(milliseconds: 10),
        );
        await viewModel.load();
        expect(
          viewModel.state.dataOrNull!.options.single.label,
          contains('LOT-28755'),
        );
        viewModel.setQuery('a');
        viewModel.setQuery('ab');
        await Future<void>.delayed(const Duration(milliseconds: 60));
        expect(server.searchQueries.where((q) => q['q'] != null), hasLength(1));
        await viewModel.setType(SubjectType.party);
        expect(
          viewModel.state.dataOrNull!.options.single.label,
          'Édouard Gillet',
        );
        viewModel.dispose();
      },
    );
  });
}
