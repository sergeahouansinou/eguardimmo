import 'dart:typed_data';

import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/features/agency/inspections/capture/capture_models.dart';
import 'package:eguardimmo/features/agency/inspections/capture/pdf_image.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection_catalog.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection_commands.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection_element.dart';
import 'package:eguardimmo/features/agency/inspections/services/agency_inspections_service.dart';
import 'package:eguardimmo/features/agency/inspections/services/inspection_lookup_service.dart';
import 'package:eguardimmo/features/agency/inspections/services/inspection_photo_cache.dart';
import 'package:eguardimmo/features/agency/inspections/services/inspection_report_builder.dart';
import 'package:eguardimmo/features/agency/inspections/viewmodels/inspection_config_viewmodel.dart';
import 'package:eguardimmo/features/agency/inspections/viewmodels/inspection_detail_viewmodel.dart';
import 'package:eguardimmo/features/agency/inspections/viewmodels/inspection_element_viewmodel.dart';
import 'package:eguardimmo/features/agency/inspections/viewmodels/inspection_form_viewmodel.dart';
import 'package:eguardimmo/features/agency/inspections/viewmodels/inspection_signature_viewmodel.dart';
import 'package:eguardimmo/features/agency/inspections/viewmodels/inspections_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/fakes.dart';
import 'inspections_api.dart';

final _org = agencyOrgId;
final _today = AppClock(read: () => DateTime(2026, 12, 21, 12));

void main() {
  late InspectionsApi server;
  late FakeApiClient api;
  late AgencyInspectionsService service;
  late InspectionLookupService lookup;

  setUp(() {
    server = InspectionsApi();
    api = FakeApiClient(server.call);
    service = AgencyInspectionsService(api, photoCache: InspectionPhotoCache());
    lookup = InspectionLookupService(api);
  });

  List<RecordedCall> posts() =>
      api.calls.where((c) => c.method == 'POST').toList();

  group('InspectionsViewModel', () {
    test('filtre de statut appliqué sur les lignes chargées', () async {
      final viewModel = InspectionsViewModel(
        service,
        _org,
        InspectionKind.exit,
      );
      await viewModel.load();
      final rows = viewModel.state.dataOrNull!;
      expect(viewModel.visible(rows), hasLength(2));
      viewModel.selectStatus(InspectionStatus.recorded);
      expect(viewModel.visible(rows).single.reference, 'INS-000002');
      viewModel.selectStatus(null);
      expect(viewModel.visible(rows), hasLength(2));
    });

    test('lecture en échec : état d’erreur, puis relecture', () async {
      server.script['GET /reporting/inspections'] = [networkFailure()];
      final viewModel = InspectionsViewModel(
        service,
        _org,
        InspectionKind.entry,
      );
      await viewModel.load();
      expect(viewModel.state.dataOrNull, isNull);
      await viewModel.load();
      expect(viewModel.state.dataOrNull, hasLength(1));
    });
  });

  group('InspectionFormViewModel', () {
    InspectionFormViewModel build({
      InspectionKind kind = InspectionKind.entry,
    }) => InspectionFormViewModel(
      service,
      lookup,
      _today,
      _org,
      initialKind: kind,
    );

    test(
      'valeurs par défaut : aujourd’hui, par l’agence, un champ requis',
      () async {
        final viewModel = build();
        await viewModel.load();
        expect(viewModel.date, '21/12/2026');
        expect(viewModel.performer, InspectionPerformer.agent);
        expect(viewModel.missingCount, 1);
        expect(viewModel.leaseError, isNull);
      },
    );

    test('envoi sans bail : erreur, aucun appel', () async {
      final viewModel = build();
      await viewModel.load();
      expect(await viewModel.submit(), isNull);
      expect(viewModel.leaseError, InspectionFormViewModel.leaseRequired);
      expect(posts(), isEmpty);
    });

    test('dates refusées : futur, avant 2001 et illisible', () async {
      final viewModel = build();
      await viewModel.load();
      viewModel.setDate('22/12/2026');
      expect(viewModel.dateError, InspectionFormViewModel.dateFuture);
      viewModel.setDate('01/01/1999');
      expect(viewModel.dateError, InspectionFormViewModel.dateInvalid);
      viewModel.setDate('31/02/2026');
      expect(viewModel.dateError, InspectionFormViewModel.dateInvalid);
      viewModel.setDate('21/12/2026');
      expect(viewModel.dateError, isNull);
    });

    test('passer à l’entrée efface la conformité', () async {
      final viewModel = build(kind: InspectionKind.exit);
      await viewModel.load();
      viewModel.setExitMatches(ExitConformity.no);
      viewModel.setKind(InspectionKind.entry);
      expect(viewModel.exitMatches, ExitConformity.unknown);
    });

    test(
      'envoi : corps du brouillon, clé stable sur un renvoi identique',
      () async {
        final viewModel = build();
        await viewModel.load();
        viewModel.selectLease(viewModel.state.dataOrNull!.first);
        server.script['POST /leases/${viewModel.lease!.id}/inspections'] = [
          networkFailure(),
        ];
        final first = await viewModel.submit();
        expect(first, isA<WriteRefused>());
        final second = await viewModel.submit();
        expect(second, isA<WriteDone>());
        final keys = posts().map((c) => (c.body! as Map)['client_id']).toList();
        expect(keys, hasLength(2));
        expect(keys[0], keys[1]);
        expect(viewModel.created, isNotNull);
      },
    );

    test('« Entrée du jour » : aucun bail ne débute aujourd’hui', () async {
      final viewModel = build();
      await viewModel.load();
      expect(viewModel.todayEntry(), InspectionFormViewModel.noLeaseToday);
      expect(viewModel.lease, isNull);
    });

    test(
      '« Depuis l’entrée » : aucune entrée à reprendre, puis annulation',
      () async {
        final viewModel = build();
        await viewModel.load();
        expect(
          await viewModel.exitFromEntry(),
          InspectionFormViewModel.noEntryToCopy,
        );
        viewModel.undoExpress();
        expect(viewModel.expressMessage, isNull);
      },
    );
  });

  group('InspectionDetailViewModel', () {
    test('lecture : fiche et contexte de la liste', () async {
      final viewModel = InspectionDetailViewModel(service, _org, entryId);
      await viewModel.load();
      final detail = viewModel.state.dataOrNull!;
      expect(detail.inspection.reference, 'INS-000001');
      expect(detail.context!.tenantsLabel, 'Denise Pichon');
    });

    test('publication : POST puis fiche relue', () async {
      final viewModel = InspectionDetailViewModel(service, _org, entryId);
      await viewModel.load();
      expect(await viewModel.publish(), isA<WriteDone>());
      expect(viewModel.state.dataOrNull!.inspection.isPublished, isTrue);
    });

    test('publication refusée en 409 : refus rendu et fiche relue', () async {
      server.script['POST /inspections/$entryId/publish'] = [
        problem(409, 'conflict', 'Déjà publié.'),
      ];
      final viewModel = InspectionDetailViewModel(service, _org, entryId);
      await viewModel.load();
      server.entry = 'inspection_published_show';
      final result = await viewModel.publish();
      expect(result, isA<WriteRefused>());
      expect(viewModel.state.dataOrNull!.inspection.isPublished, isTrue);
    });
  });

  group('InspectionElementViewModel', () {
    Future<InspectionElementViewModel> build() async {
      final viewModel = InspectionElementViewModel(
        service,
        lookup,
        _org,
        entryId,
      );
      await viewModel.load();
      return viewModel;
    }

    test('envoi incomplet : erreurs par champ, aucun appel', () async {
      final viewModel = await build();
      expect(await viewModel.submit(), isNull);
      expect(viewModel.zoneError, InspectionElementViewModel.zoneRequired);
      expect(viewModel.typeError, InspectionElementViewModel.typeRequired);
      expect(
        viewModel.conditionError,
        InspectionElementViewModel.conditionRequired,
      );
      expect(posts(), isEmpty);
    });

    test(
      'relevé : entier, décimal à virgule ou point, trois décimales au plus',
      () async {
        final viewModel = await build();
        for (final valid in ['12', '12,5', '12.345', '']) {
          viewModel.setMeter(valid);
          expect(viewModel.meterError, isNull, reason: valid);
        }
        for (final invalid in ['abc', '12,3456', '1 2', '-1']) {
          viewModel.setMeter(invalid);
          expect(
            viewModel.meterError,
            InspectionElementViewModel.meterInvalid,
            reason: invalid,
          );
        }
      },
    );

    test('photos : cinq au plus', () async {
      final viewModel = await build();
      final photo = ElementPhotoUpload(bytes: Uint8List(1), name: 'p.jpg');
      for (var i = 0; i < 5; i++) {
        expect(viewModel.addPhoto(photo), isTrue);
      }
      expect(viewModel.canAddPhoto, isFalse);
      expect(viewModel.addPhoto(photo), isFalse);
      viewModel.removePhoto(0);
      expect(viewModel.canAddPhoto, isTrue);
    });

    test('envoi complet : un POST, clé stable après échec réseau', () async {
      final viewModel = await build();
      final catalogs = viewModel.state.dataOrNull!;
      viewModel
        ..selectZone(catalogs.zones.first)
        ..selectType(catalogs.types.first)
        ..selectCondition(ElementCondition.broken);
      server.script['POST /inspections/$entryId/elements'] = [networkFailure()];
      expect(await viewModel.submit(), isA<WriteRefused>());
      expect(await viewModel.submit(), isA<WriteDone>());
      final keys = posts().map((c) => firstFormField(c, 'client_id')).toList();
      expect(keys[0], keys[1]);
    });

    test('création d’un type : ajouté au catalogue et sélectionné', () async {
      final viewModel = await build();
      final before = viewModel.state.dataOrNull!.types.length;
      expect(
        await viewModel.createEntry(CatalogKind.type, 'Rideau'),
        isA<WriteDone>(),
      );
      expect(viewModel.state.dataOrNull!.types, hasLength(before + 1));
      expect(viewModel.type!.name, 'Rideau');
    });
  });

  group('InspectionConfigViewModel', () {
    test('étage : vide = 0, plage de -5 à 60', () {
      expect(InspectionConfigViewModel.parseFloor(''), 0);
      expect(InspectionConfigViewModel.parseFloor(' 3 '), 3);
      expect(InspectionConfigViewModel.parseFloor('-5'), -5);
      expect(InspectionConfigViewModel.parseFloor('60'), 60);
      expect(InspectionConfigViewModel.parseFloor('61'), isNull);
      expect(InspectionConfigViewModel.parseFloor('-6'), isNull);
    });

    test('étage hors plage : refus local, aucune écriture', () async {
      final viewModel = InspectionConfigViewModel(lookup, _org);
      await viewModel.load();
      final result = await viewModel.save(name: 'Patio', floorText: '99');
      expect(result, isA<WriteRefused>());
      expect(posts(), isEmpty);
    });

    test('création d’un type : pas d’étage envoyé, liste relue', () async {
      final viewModel = InspectionConfigViewModel(lookup, _org)
        ..selectKind(CatalogKind.type);
      await viewModel.load();
      server.types = 'types_custom';
      expect(
        await viewModel.save(name: 'Rideau', floorText: '5'),
        isA<WriteDone>(),
      );
      expect((posts().single.body! as Map).containsKey('floor'), isFalse);
      expect(viewModel.state.dataOrNull!.types.last.name, 'Rideau');
    });

    test('suppression : DELETE puis liste relue, 404 relit aussi', () async {
      server.zones = 'zones_custom';
      final viewModel = InspectionConfigViewModel(lookup, _org);
      await viewModel.load();
      final custom = viewModel.state.dataOrNull!.zones.last;
      expect(custom.system, isFalse);
      server.zones = 'zones';
      expect(await viewModel.remove(custom), isA<WriteDone>());
      expect(viewModel.state.dataOrNull!.zones.any((z) => !z.system), isFalse);
    });
  });

  group('InspectionSignatureViewModel', () {
    InspectionSignatureViewModel build() => InspectionSignatureViewModel(
      service,
      InspectionReportBuilder(service),
      _today,
      _org,
      entryId,
      'Koffi Adjovi',
      'Agence Rhône Immo',
    );

    final signature = SignatureImage(
      png: Uint8List(1),
      pdf: PdfImage.rgba(rgba: Uint8List(4), width: 1, height: 1),
    );

    setUp(() => server.entry = 'inspection_in_progress');

    test('client prérempli depuis le locataire, étape informations', () async {
      final viewModel = build();
      await viewModel.load();
      expect(viewModel.step, SignatureStep.info);
      expect(viewModel.firstName, 'Denise');
      expect(viewModel.lastName, 'Pichon');
    });

    test('état déjà clôturé : directement à l’étape finale', () async {
      server.entry = 'inspection_recorded_show';
      final viewModel = build();
      await viewModel.load();
      expect(viewModel.step, SignatureStep.done);
    });

    test('continuer : nom, prénom et e-mail valides exigés', () async {
      final viewModel = build();
      await viewModel.load();
      expect(viewModel.continueToSignatures(), isFalse);
      expect(viewModel.emailBad, isTrue);
      viewModel.setEmail('pas-une-adresse');
      expect(viewModel.continueToSignatures(), isFalse);
      viewModel.setEmail('denise@example.test');
      expect(viewModel.continueToSignatures(), isTrue);
      expect(viewModel.step, SignatureStep.inspector);
    });

    test('étapes : signature de l’inspecteur, retour en arrière', () async {
      final viewModel = build();
      await viewModel.load();
      viewModel
        ..setEmail('denise@example.test')
        ..continueToSignatures()
        ..confirmInspector(signature);
      expect(viewModel.step, SignatureStep.client);
      viewModel.previous();
      expect(viewModel.step, SignatureStep.inspector);
      viewModel.previous();
      expect(viewModel.step, SignatureStep.info);
    });

    test('motif de refus : de 2 à 500 caractères utiles', () {
      expect(InspectionSignatureViewModel.reasonValid(' a '), isFalse);
      expect(InspectionSignatureViewModel.reasonValid('ab'), isTrue);
      expect(InspectionSignatureViewModel.reasonValid('a' * 501), isFalse);
    });

    test(
      'clôture sans signature de l’inspecteur : ignorée, aucun appel',
      () async {
        final viewModel = build();
        await viewModel.load();
        expect(await viewModel.confirmClient(signature), isA<WriteIgnored>());
        expect(posts(), isEmpty);
      },
    );
  });
}
