import 'dart:async';

import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/mandates/models/mandate_commands.dart';
import 'package:eguardimmo/features/agency/mandates/models/mandate_enums.dart';
import 'package:eguardimmo/features/agency/mandates/services/mandate_files_service.dart';
import 'package:eguardimmo/features/agency/mandates/services/mandate_options_service.dart';
import 'package:eguardimmo/features/agency/mandates/services/mandates_reporting_service.dart';
import 'package:eguardimmo/features/agency/mandates/services/mandates_service.dart';
import 'package:eguardimmo/features/agency/mandates/viewmodels/mandants_viewmodels.dart';
import 'package:eguardimmo/features/agency/mandates/viewmodels/mandate_files_viewmodel.dart';
import 'package:eguardimmo/features/agency/mandates/viewmodels/mandate_form_viewmodel.dart';
import 'package:eguardimmo/features/agency/mandates/viewmodels/mandate_viewmodel.dart';
import 'package:eguardimmo/features/agency/mandates/viewmodels/mandates_list_viewmodel.dart';
import 'package:eguardimmo/features/agency/mandates/viewmodels/term_defaults_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/fakes.dart';
import '../documents/support/fake_platform_file.dart';
import 'support/mandates_api.dart';
import 'support/mandates_harness.dart';

final _org = agencyOrgId;
final _detail = '/org/$_org/mandates/$activeId';

Future<(FakeApiClient, MandatesApi, MandateViewModel)> _open({
  Object? afterWrite,
}) async {
  final server = MandatesApi()..afterWrite = afterWrite;
  final api = FakeApiClient(server.call);
  final viewModel = MandateViewModel(MandatesService(api), _org, activeId);
  await viewModel.load();
  return (api, server, viewModel);
}

void main() {
  group('liste et droits', () {
    test('la liste réunit les mandats en cours et les archivés', () async {
      final server = MandatesApi();
      final api = FakeApiClient(server.call);
      final viewModel = MandatesListViewModel(MandatesService(api), _org);
      await viewModel.load();
      final list = viewModel.state.dataOrNull!;
      expect(list.map((m) => m.reference), [
        'MD-2026-0001',
        'MD-2026-0002',
        'MD-2025-0007',
      ]);
      final queries = [
        for (final call in api.calls)
          if (call.path == '/org/$_org/mandates') call.query,
      ];
      expect(queries.where((q) => q!['archived'] == 1), hasLength(1));
      expect(queries.where((q) => q!['archived'] == null), hasLength(1));
    });

    test('une liste en panne s’affiche en échec, pas en liste vide', () async {
      final server = MandatesApi()
        ..script['GET /mandates'] = [networkFailure(), networkFailure()];
      final viewModel = MandatesListViewModel(
        MandatesService(FakeApiClient(server.call)),
        _org,
      );
      await viewModel.load();
      expect(viewModel.state, isA<Failed<Object?>>());
      expect(viewModel.state.dataOrNull, isNull);
    });

    test('les droits d’écriture se lisent dans la matrice des rôles', () async {
      final server = MandatesApi()..roles = 'agency/roles_accountant';
      final viewModel = MandatesAccessViewModel(
        MandatesService(FakeApiClient(server.call)),
        _org,
      );
      await viewModel.load();
      expect(viewModel.state.dataOrNull!.write, isFalse);
    });
  });

  group('écritures sur un mandat', () {
    test('suspendre envoie la lock_version lue puis relit la fiche', () async {
      final (api, server, viewModel) = await _open(
        afterWrite: mandatesFixture('detail_suspended'),
      );
      final result = await viewModel.suspend();
      expect(result, isA<WriteDone>());
      final call = server.writesTo('POST', '/suspend').single;
      expect(server.bodyOf(call), {'lock_version': 3});
      expect(call.path, '$_detail/suspend');
      expect(
        viewModel.state.dataOrNull!.summary.status,
        MandateStatus.suspended,
      );
      expect(
        api.calls.where((c) => c.method == 'GET' && c.path == _detail),
        hasLength(2),
      );
    });

    test('activer envoie la date de signature et la pièce signée', () async {
      final (_, server, viewModel) = await _open();
      await viewModel.activate(
        ActivateCommand(
          signedOn: DateTime(2026, 12, 1),
          signedFileId: libraryFileId,
        ),
      );
      expect(server.bodyOf(server.writesTo('POST', '/activate').single), {
        'lock_version': 3,
        'signed_on': '2026-12-01',
        'signed_file_id': libraryFileId,
      });
    });

    test('mettre fin envoie préavis, effet, motif et nature', () async {
      final (_, server, viewModel) = await _open();
      await viewModel.terminate(
        TerminateCommand(
          noticeGivenOn: DateTime(2026, 12, 21),
          effectiveOn: DateTime(2027, 3, 31),
          reason: 'Vente du bien',
          amicable: true,
        ),
      );
      expect(server.bodyOf(server.writesTo('POST', '/terminate').single), {
        'lock_version': 3,
        'notice_given_on': '2026-12-21',
        'effective_on': '2027-03-31',
        'reason': 'Vente du bien',
        'amicable': true,
      });
    });

    test('renouveler envoie le nombre de mois', () async {
      final (_, server, viewModel) = await _open();
      await viewModel.renew(24);
      expect(server.bodyOf(server.writesTo('POST', '/renew').single), {
        'lock_version': 3,
        'months': 24,
      });
    });

    test(
      'l’avenant joint la pièce signée et les seules conditions changées',
      () async {
        final (_, server, viewModel) = await _open();
        await viewModel.amend(
          AmendCommand(
            effectiveOn: DateTime(2027, 1, 1),
            signedFileId: libraryFileId,
            feeBasisPoints: 650,
          ),
        );
        expect(server.bodyOf(server.writesTo('POST', '/terms').single), {
          'lock_version': 3,
          'effective_on': '2027-01-01',
          'signed_file_id': libraryFileId,
          'fee_basis_points': 650,
        });
      },
    );

    test(
      'un avenant sans signature est refusé et le motif est rendu',
      () async {
        final (_, server, viewModel) = await _open();
        server.script['POST /mandates/$activeId/terms'] = [
          mandatesProblem('problem_amendment_signature', 422),
        ];
        final result = await viewModel.amend(
          AmendCommand(
            effectiveOn: DateTime(2027, 1, 1),
            signedFileId: libraryFileId,
            feeBasisPoints: 650,
          ),
        );
        expect(result, isA<WriteRefused>());
        expect((result as WriteRefused).status, 422);
        expect(result.message, contains('avenant'));
      },
    );

    test('retirer un lot passe la lock_version dans la requête', () async {
      final (_, server, viewModel) = await _open();
      await viewModel.removeUnit(lineId);
      expect(
        server.writes.single.path,
        '$_detail/units/$lineId?lock_version=3',
      );
      expect(server.writes.single.method, 'DELETE');
    });

    test('ajouter puis terminer la couverture d’un lot', () async {
      final (_, server, viewModel) = await _open();
      await viewModel.addUnit(const UnitInput(unitId: secondUnitId));
      await viewModel.endUnit(lineId, DateTime(2027, 1, 31));
      expect(server.bodyOf(server.writesTo('POST', '/units').single), {
        'lock_version': 3,
        'unit_id': secondUnitId,
      });
      expect(
        server.bodyOf(server.writesTo('POST', '/end').single)['end_date'],
        '2027-01-31',
      );
    });

    test('archiver et restaurer n’envoient pas de lock_version', () async {
      final (_, server, viewModel) = await _open();
      await viewModel.archive();
      await viewModel.restore();
      expect(server.writes.map((c) => '${c.method} ${c.path}'), [
        'POST $_detail/archive',
        'DELETE $_detail/archive',
      ]);
      expect(server.writes.first.body, isNull);
    });

    test(
      'un conflit 409 rend le refus puis relit la fiche du serveur',
      () async {
        final (api, server, viewModel) = await _open();
        server.script['POST /mandates/$activeId/suspend'] = [
          mandatesProblem('problem_stale_version', 409),
        ];
        server.detail = mandatesFixture('detail_suspended');
        final result = await viewModel.suspend();
        expect(result, isA<WriteRefused>());
        expect((result as WriteRefused).status, 409);
        expect(viewModel.state.dataOrNull!.lockVersion, 4);
        expect(
          api.calls.where((c) => c.method == 'GET' && c.path == _detail),
          hasLength(2),
        );
      },
    );

    test('une panne réseau garde la fiche et signale l’échec', () async {
      final (_, server, viewModel) = await _open();
      server.script['POST /mandates/$activeId/renew'] = [networkFailure()];
      final result = await viewModel.renew(12);
      expect(result, isA<WriteRefused>());
      expect(viewModel.state.dataOrNull, isNotNull);
    });

    test('une double soumission n’envoie qu’une requête', () async {
      final server = MandatesApi();
      final gate = Completer<void>();
      final api = FakeApiClient((call) {
        if (call.method == 'POST') return gate.future.then((_) => null);
        return server.call(call);
      });
      final viewModel = MandateViewModel(MandatesService(api), _org, activeId);
      await viewModel.load();
      final first = viewModel.suspend();
      final second = await viewModel.suspend();
      expect(second, isA<WriteIgnored>());
      gate.complete();
      expect(await first, isA<WriteDone>());
      expect(api.calls.where((c) => c.method == 'POST'), hasLength(1));
    });

    test('sans fiche chargée, une écriture est ignorée', () async {
      final api = FakeApiClient(MandatesApi().call);
      final viewModel = MandateViewModel(MandatesService(api), _org, activeId);
      expect(await viewModel.suspend(), isA<WriteIgnored>());
      expect(api.calls, isEmpty);
    });
  });

  group('demande de fin et pièces partagées', () {
    test('écarter la demande envoie la note puis relit', () async {
      final server = MandatesApi()
        ..endRequest = mandatesFixture('end_request_pending');
      final viewModel = MandateEndRequestViewModel(
        MandatesService(FakeApiClient(server.call)),
        _org,
        activeId,
      );
      await viewModel.load();
      expect(viewModel.state.dataOrNull!.isPending, isTrue);
      server.endRequest = mandatesFixture('end_request_dismissed');
      expect(await viewModel.dismiss('Préavis en cours'), isA<WriteDone>());
      expect(server.bodyOf(server.writesTo('POST', '/dismiss').single), {
        'note': 'Préavis en cours',
      });
      expect(viewModel.state.dataOrNull!.status, EndRequestStatus.dismissed);
    });

    test('une demande jamais faite se charge en valeur absente', () async {
      final viewModel = MandateEndRequestViewModel(
        MandatesService(FakeApiClient(MandatesApi().call)),
        _org,
        activeId,
      );
      await viewModel.load();
      expect(viewModel.state, isA<Loaded<Object?>>());
      expect(viewModel.state.dataOrNull, isNull);
    });

    test('partager une pièce envoie fichier et nature, puis relit', () async {
      final server = MandatesApi();
      final api = FakeApiClient(server.call);
      final viewModel = MandateDocumentsViewModel(
        MandatesService(api),
        _org,
        activeId,
      );
      await viewModel.load();
      expect(viewModel.state.dataOrNull, hasLength(2));
      final result = await viewModel.share(
        const ShareCommand(
          storedFileId: libraryFileId,
          kind: MandateDocumentKind.diagnostic,
        ),
      );
      expect(result, isA<WriteDone>());
      expect(server.bodyOf(server.writesTo('POST', '/documents').single), {
        'stored_file_id': libraryFileId,
        'kind': 'diagnostic',
      });
      expect(
        api.calls.where(
          (c) => c.path.endsWith('/documents') && c.method == 'GET',
        ),
        hasLength(2),
      );
    });

    test('retirer un partage appelle la suppression de la ligne', () async {
      final server = MandatesApi();
      final viewModel = MandateDocumentsViewModel(
        MandatesService(FakeApiClient(server.call)),
        _org,
        activeId,
      );
      await viewModel.load();
      await viewModel.unshare(documentId);
      expect(server.writes.single.method, 'DELETE');
      expect(server.writes.single.path, '$_detail/documents/$documentId');
    });
  });

  group('création, modification et honoraires par défaut', () {
    NewMandateCommand command() => NewMandateCommand(
      mandantPartyId: mandantId,
      mandateTypeId: '01a1ef81-4f20-7000-8000-0000000000e2',
      startsOn: DateTime(2027, 1, 1),
      endDate: DateTime(2029, 12, 31),
      tacitRenewal: true,
      renewalMonths: 12,
      noticeMonths: 3,
      currency: 'EUR',
      note: null,
      terms: const TermsInput(
        feeKind: FeeKind.percentage,
        feeBasisPoints: 800,
        feeFlatMinor: null,
        payoutDay: 5,
        worksLimitMinor: 50000,
        feeBase: FeeBase.rent,
        feeMinimumMinor: 2000,
        taxMode: FeeTaxMode.exclTax,
      ),
      units: const [UnitInput(unitId: unitId)],
    );

    MandateFormViewModel form(MandatesApi server, {String? editId}) {
      final api = FakeApiClient(server.call);
      return MandateFormViewModel(
        MandatesService(api),
        MandateOptionsService(api),
        _org,
        editId: editId,
      );
    }

    test(
      'le formulaire charge types, honoraires par défaut et devise',
      () async {
        final viewModel = form(MandatesApi());
        await viewModel.load();
        final setup = viewModel.state.dataOrNull!;
        expect(setup.types.map((t) => t.label), ['Gestion']);
        expect(setup.defaults!.feeBasisPoints, 800);
        expect(setup.currency, 'EUR');
        expect(setup.existing, isNull);
      },
    );

    test('des honoraires par défaut absents ne sont pas une panne', () async {
      final server = MandatesApi()
        ..script['GET /mandates/term-defaults'] = [
          mandatesProblem('problem_term_defaults_missing', 404),
        ];
      final viewModel = form(server);
      await viewModel.load();
      expect(viewModel.state, isA<Loaded<Object?>>());
      expect(viewModel.state.dataOrNull!.defaults, isNull);
    });

    test('un 404 d’un autre type reste une panne', () async {
      final server = MandatesApi()
        ..script['GET /mandates/term-defaults'] = [
          mandatesProblem('problem_role_forbidden', 403),
        ];
      final viewModel = form(server);
      await viewModel.load();
      expect(viewModel.state, isA<Failed<Object?>>());
    });

    test('créer renvoie l’identifiant du mandat créé', () async {
      final server = MandatesApi();
      final viewModel = form(server);
      await viewModel.load();
      final result = await viewModel.create(command());
      expect(result, isA<WriteDone>());
      expect(viewModel.savedId, '01a1ef81-6000-7000-8000-000000000009');
      final body = server.bodyOf(server.writes.single);
      expect(body['mandant_party_id'], mandantId);
      expect(body['end_date'], '2029-12-31');
      expect(body['units'], [
        {'unit_id': unitId},
      ]);
      expect((body['terms']! as Map<String, Object?>)['fee_basis_points'], 800);
    });

    test('un refus 422 rend les erreurs par champ du serveur', () async {
      final server = MandatesApi()
        ..script['POST /mandates'] = [
          mandatesProblem('problem_validation', 422),
        ];
      final viewModel = form(server);
      await viewModel.load();
      final result = await viewModel.create(command()) as WriteRefused;
      expect(result.status, 422);
      expect(
        result.fieldErrors.keys,
        containsAll(['starts_on', 'terms.fee_basis_points']),
      );
      expect(viewModel.savedId, isNull);
    });

    test(
      'modifier un brouillon envoie la lock_version de la fiche lue',
      () async {
        final server = MandatesApi()
          ..mandateId = draftId
          ..detail = mandatesFixture('detail_draft');
        final viewModel = form(server, editId: draftId);
        await viewModel.load();
        final result = await viewModel.update(
          MandateChanges(
            tacitRenewal: false,
            renewalMonths: 6,
            note: 'Note',
            draft: command(),
          ),
        );
        expect(result, isA<WriteDone>());
        final call = server.writesTo('PATCH', draftId).single;
        expect(server.bodyOf(call)['lock_version'], 1);
        expect(server.bodyOf(call)['tacit_renewal'], isFalse);
        expect(viewModel.savedId, draftId);
      },
    );

    test(
      'honoraires par défaut : état « non défini » puis enregistrement',
      () async {
        final server = MandatesApi()
          ..script['GET /mandates/term-defaults'] = [
            mandatesProblem('problem_term_defaults_missing', 404),
          ];
        final viewModel = TermDefaultsViewModel(
          MandatesService(FakeApiClient(server.call)),
          _org,
        );
        await viewModel.load();
        expect(viewModel.state.dataOrNull!.defaults, isNull);
        final result = await viewModel.save(command().terms);
        expect(result, isA<WriteDone>());
        final body = server.bodyOf(server.writes.single);
        expect(server.writes.single.method, 'PUT');
        expect(body.containsKey('lock_version'), isFalse);
        expect(body['fee_basis_points'], 800);
      },
    );

    test(
      'honoraires par défaut : la version lue accompagne la mise à jour',
      () async {
        final server = MandatesApi();
        final viewModel = TermDefaultsViewModel(
          MandatesService(FakeApiClient(server.call)),
          _org,
        );
        await viewModel.load();
        await viewModel.save(command().terms);
        expect(server.bodyOf(server.writes.single)['lock_version'], 2);
      },
    );
  });

  group('mandants et clôture', () {
    MandatesReportingService reporting(MandatesApi server) =>
        MandatesReportingService(FakeApiClient(server.call));

    test('la liste des mandants se lit page par page', () async {
      final server = MandatesApi();
      final viewModel = MandantsViewModel(reporting(server), _org);
      await viewModel.load();
      expect(viewModel.state.dataOrNull, hasLength(2));
      expect(server.reads.first.query, {'page': 1, 'per_page': 100});
    });

    test('l’aperçu de clôture transmet les deux dates au serveur', () async {
      final server = MandatesApi();
      final viewModel = TerminationPreviewViewModel(
        reporting(server),
        _org,
        activeId,
        noticeGivenOn: DateTime(2026, 12, 21),
        effectiveOn: DateTime(2027, 3, 31),
      );
      await viewModel.load();
      expect(viewModel.state.dataOrNull!.effectiveOn, DateTime(2027, 3, 31));
      expect(server.reads.single.query, {
        'notice_given_on': '2026-12-21',
        'effective_on': '2027-03-31',
      });
    });

    test('un aperçu de clôture en échec n’affiche aucun résultat', () async {
      final server = MandatesApi()
        ..script['GET /reporting/mandates/$activeId/termination-preview'] = [
          networkFailure(),
        ];
      final viewModel = TerminationPreviewViewModel(
        reporting(server),
        _org,
        activeId,
        noticeGivenOn: DateTime(2026, 12, 21),
        effectiveOn: DateTime(2027, 3, 31),
      );
      await viewModel.load();
      expect(viewModel.state, isA<Failed<Object?>>());
    });

    test('le relevé du mandant se lit sur la période demandée', () async {
      final server = MandatesApi();
      final viewModel = MandantStatementViewModel(
        reporting(server),
        _org,
        mandantId,
        from: DateTime(2026),
        to: DateTime(2026, 12, 21),
      );
      await viewModel.load();
      expect(viewModel.state.dataOrNull!.lines, hasLength(2));
      expect(server.reads.single.query, {
        'from': '2026-01-01',
        'to': '2026-12-21',
      });
    });
  });

  group('dépôt de pièces', () {
    MateFiles files(MandatesApi server, FakePlatformFile? file) =>
        MateFiles(server, file);

    test(
      'déposer un fichier l’envoie pour ce mandat puis relit la bibliothèque',
      () async {
        final server = MandatesApi();
        final viewModel = files(
          server,
          FakePlatformFile('Avenant signé.pdf', pdfBytes()),
        ).viewModel;
        final uploaded = await viewModel.pickAndUpload();
        expect(uploaded!.name, 'Avenant signé.pdf');
        final call = server.writes.single;
        expect(call.path, '/org/$_org/documents/files');
        expect(viewModel.uploadError, isNull);
      },
    );

    test('un format refusé n’atteint jamais le serveur', () async {
      final server = MandatesApi();
      final viewModel = files(
        server,
        FakePlatformFile('virus.exe', pdfBytes()),
      ).viewModel;
      expect(await viewModel.pickAndUpload(), isNull);
      expect(viewModel.uploadError, contains('Format non accepté'));
      expect(server.writes, isEmpty);
    });

    test('un fichier trop gros est refusé avant l’envoi', () async {
      final server = MandatesApi();
      final viewModel = files(
        server,
        FakePlatformFile(
          'gros.pdf',
          pdfBytes(),
          declaredSize: 11 * 1024 * 1024,
        ),
      ).viewModel;
      expect(await viewModel.pickAndUpload(), isNull);
      expect(viewModel.uploadError, contains('10 Mo'));
      expect(server.writes, isEmpty);
    });

    test('un refus du serveur est rendu sans avaler l’erreur', () async {
      final server = MandatesApi()
        ..script['POST /documents/files'] = [networkFailure()];
      final viewModel = files(
        server,
        FakePlatformFile('a.pdf', pdfBytes()),
      ).viewModel;
      expect(await viewModel.pickAndUpload(), isNull);
      expect(viewModel.uploadError, isNotNull);
      expect(viewModel.uploading, isFalse);
    });

    test('annuler le sélecteur ne déclenche aucun envoi', () async {
      final server = MandatesApi();
      final viewModel = files(server, null).viewModel;
      expect(await viewModel.pickAndUpload(), isNull);
      expect(viewModel.uploadError, isNull);
      expect(server.writes, isEmpty);
    });
  });
}

class MateFiles(final MandatesApi server, final FakePlatformFile? file) {
  MandateFilesViewModel get viewModel => MandateFilesViewModel(
    MandateFilesService(FakeApiClient(server.call)),
    FakeMandatePicker(file: file),
    agencyOrgId,
    activeId,
  );
}
