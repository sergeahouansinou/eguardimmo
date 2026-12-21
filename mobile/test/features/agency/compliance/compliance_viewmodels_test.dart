import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/compliance/models/attachment.dart';
import 'package:eguardimmo/features/agency/compliance/models/certificate_state.dart';
import 'package:eguardimmo/features/agency/compliance/models/certificate_subject.dart';
import 'package:eguardimmo/features/agency/compliance/models/certificate_type.dart';
import 'package:eguardimmo/features/agency/compliance/models/compliance_args.dart';
import 'package:eguardimmo/features/agency/compliance/models/subject_option.dart';
import 'package:eguardimmo/features/agency/compliance/services/compliance_service.dart';
import 'package:eguardimmo/features/agency/compliance/services/subject_lookup_service.dart';
import 'package:eguardimmo/features/agency/compliance/viewmodels/certificate_form_seed_viewmodel.dart';
import 'package:eguardimmo/features/agency/compliance/viewmodels/certificate_form_viewmodel.dart';
import 'package:eguardimmo/features/agency/compliance/viewmodels/compliance_viewmodels.dart';
import 'package:eguardimmo/features/agency/compliance/viewmodels/subject_search_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/fakes.dart';
import 'support/compliance_api.dart';

final today = DateTime(2026, 12, 21, 9);

class Setup(
  final ComplianceApi server,
  final FakeApiClient api,
  final ComplianceService service,
) {}

Setup setup([ComplianceApi? existing]) {
  final server = existing ?? ComplianceApi();
  final api = FakeApiClient(server.call);
  return Setup(server, api, ComplianceService(api));
}

Future<List<CertificateType>> loadTypes(Setup s) =>
    s.service.types(agencyOrgId);

Future<CertificateFormViewModel> creation(Setup s) async {
  final types = await loadTypes(s);
  return CertificateFormViewModel(s.service, agencyOrgId, types, today);
}

Attachment pdf() => Attachment.inspect(pdfBytes(), 'dpe.pdf');

SubjectOption leaseOption() => SubjectOption(
  subject: CertificateSubject(SubjectKind.lease, leaseId),
  title: 'BL-2026-76772',
);

void fillValid(CertificateFormViewModel form, List<CertificateType> types) {
  form
    ..selectType(types.firstWhere((t) => t.id == dpeTypeId))
    ..selectSubject(leaseOption())
    ..setValue('energy_class', 'C')
    ..attach(pdf());
}

void main() {
  group('ComplianceService', () {
    test('suit le curseur jusqu’à la dernière page', () async {
      final calls = <Map<String, Object?>>[];
      final server = ComplianceApi();
      final api = FakeApiClient((call) {
        if (call.path.endsWith('/documents/certificates')) {
          calls.add(call.query!);
          return call.query!['cursor'] == null
              ? complianceFixture('certificates_page_1')
              : complianceFixture('certificates_page_2');
        }
        return server.call(call);
      });
      final pieces = await ComplianceService(api).certificates(agencyOrgId);
      expect(pieces.map((c) => c.id), [
        guaranteeCertificateId,
        dpeCertificateId,
        cardCertificateId,
        '01a1ef81-7000-7000-8000-000000000004',
      ]);
      expect(calls, hasLength(2));
      expect(calls.first.containsKey('cursor'), isFalse);
      expect(calls.last['cursor'], 'eyJleHBpcmVzX29uIjoiMjAyNi0xMi0wMSJ9');
    });

    test(
      'envoie le fichier en multipart avec la catégorie certificat',
      () async {
        final s = setup();
        final stored = await s.service.upload(agencyOrgId, pdf());
        expect(stored.id, uploadedFileId);
        final form = s.server.lastUpload!;
        expect(form.fields.single.key, 'category');
        expect(form.fields.single.value, 'certificate');
        expect(form.files.single.key, 'file');
        expect(form.files.single.value.filename, 'dpe.pdf');
        expect(
          form.files.single.value.contentType.toString(),
          'application/pdf',
        );
        expect(
          s.server.writes.single.path,
          '/org/$agencyOrgId/documents/files',
        );
      },
    );

    test(
      'un identifiant qui n’est pas un UUID n’atteint jamais l’API',
      () async {
        final s = setup();
        await expectLater(
          () => s.service.certificate(agencyOrgId, '../roles'),
          throwsA(anything),
        );
        expect(s.server.reads, isEmpty);
      },
    );
  });

  group('ComplianceViewModel', () {
    test('charge synthèse, pièces et types ensemble', () async {
      final s = setup();
      final vm = ComplianceViewModel(s.service, agencyOrgId);
      await vm.load();
      final data = vm.state.dataOrNull!;
      expect(data.summary.total, 4);
      expect(data.certificates, hasLength(4));
      expect(data.types, hasLength(5));
      expect(data.typeOf(dpeTypeId)?.key, 'energy_performance');
    });

    test(
      'une panne de lecture est un échec visible, pas une liste vide',
      () async {
        final s = setup();
        final failing = FakeApiClient((call) {
          if (call.path.endsWith('/certificates')) return networkFailure();
          return s.server.call(call);
        });
        final vm = ComplianceViewModel(ComplianceService(failing), agencyOrgId);
        await vm.load();
        expect(vm.state, isA<Failed<Object?>>());
      },
    );

    test('un rechargement garde les données et se rejoue', () async {
      final s = setup();
      final vm = ComplianceViewModel(s.service, agencyOrgId);
      await vm.load();
      s.server.summary = {
        'data': {
          'total': 0,
          'with_file': 0,
          'valid': 0,
          'to_renew': 0,
          'expired': 0,
          'professional_card_valid': false,
          'next_expiry': null,
          'alerts': <Object?>[],
        },
      };
      await vm.load();
      expect(vm.state.dataOrNull!.summary.total, 0);
    });
  });

  group('CertificateDetailViewModel', () {
    test('charge la pièce et sa chaîne de remplacement', () async {
      final s = setup();
      final vm = CertificateDetailViewModel(
        s.service,
        agencyOrgId,
        dpeCertificateId,
      );
      await vm.load();
      final detail = vm.state.dataOrNull!;
      expect(detail.certificate.id, dpeCertificateId);
      expect(detail.history.map((c) => c.id), [
        dpeCertificateId,
        oldDpeCertificateId,
      ]);
    });

    test('une pièce introuvable est un échec', () async {
      final s = setup();
      final vm = CertificateDetailViewModel(
        s.service,
        agencyOrgId,
        '01a1ef81-7000-7000-8000-0000000000ff',
      );
      await vm.load();
      expect(vm.state, isA<Failed<Object?>>());
    });
  });

  group('SubjectLabelResolver', () {
    test('une requête par objet, mise en cache', () async {
      final s = setup();
      final resolver = SubjectLabelResolver(
        SubjectLookupService(s.api),
        agencyOrgId,
      );
      final subject = CertificateSubject(SubjectKind.lease, leaseId);
      final first = await resolver.resolve(subject);
      final second = await resolver.resolve(subject);
      expect(first?.short, 'Bail BL-2026-76772');
      expect(identical(first, second), isTrue);
      expect(
        s.server.reads.where((c) => c.path.contains('/leases/')),
        hasLength(1),
      );
    });

    test('l’agence et les équipements ne font aucune requête', () async {
      final s = setup();
      final resolver = SubjectLabelResolver(
        SubjectLookupService(s.api),
        agencyOrgId,
      );
      final own = await resolver.resolve(
        CertificateSubject(SubjectKind.organization, agencyOrgId),
      );
      final equipment = await resolver.resolve(
        CertificateSubject(SubjectKind.equipment, leaseId),
      );
      expect(own?.title, 'Votre agence');
      expect(equipment, isNull);
      expect(s.server.reads, isEmpty);
    });

    test('une panne laisse le libellé générique sans lever d’erreur', () async {
      final failing = FakeApiClient((call) => networkFailure());
      final resolver = SubjectLabelResolver(
        SubjectLookupService(failing),
        agencyOrgId,
      );
      expect(
        await resolver.resolve(CertificateSubject(SubjectKind.lease, leaseId)),
        isNull,
      );
    });
  });

  group('SubjectSearchViewModel', () {
    test(
      'cherche avec le terme saisi et signale une liste partielle',
      () async {
        final s = setup();
        final vm = SubjectSearchViewModel(
          SubjectLookupService(s.api),
          agencyOrgId,
          SubjectKind.party,
        );
        await vm.search('Gillet');
        final result = vm.state.dataOrNull!;
        expect(result.items.single.title, 'Édouard Gillet');
        expect(result.hasMore, isTrue);
        expect(s.server.searches.single, {
          'path': '/parties',
          'per_page': 25,
          'q': 'Gillet',
        });
      },
    );

    test('un terme vide n’envoie pas de filtre', () async {
      final s = setup();
      final vm = SubjectSearchViewModel(
        SubjectLookupService(s.api),
        agencyOrgId,
        SubjectKind.unit,
      );
      await vm.search('  ');
      expect(s.server.searches.single.containsKey('q'), isFalse);
      expect(vm.state.dataOrNull!.hasMore, isFalse);
    });
  });

  group('CertificateFormSeedViewModel', () {
    test(
      'un renouvellement relit la pièce, son objet et son émetteur',
      () async {
        final s = setup();
        final labels = SubjectLabelResolver(
          SubjectLookupService(s.api),
          agencyOrgId,
        );
        final vm = CertificateFormSeedViewModel(
          s.service,
          labels,
          agencyOrgId,
          renewingId: dpeCertificateId,
        );
        await vm.load();
        final seed = vm.state.dataOrNull!;
        expect(seed.renewing?.id, dpeCertificateId);
        expect(seed.subject?.short, 'Bail BL-2026-76772');
        expect(seed.types, hasLength(5));
      },
    );

    test('une création préremplie résout l’objet fourni', () async {
      final s = setup();
      final labels = SubjectLabelResolver(
        SubjectLookupService(s.api),
        agencyOrgId,
      );
      final vm = CertificateFormSeedViewModel(
        s.service,
        labels,
        agencyOrgId,
        preset: NewCertificateArgs(
          typeId: guaranteeTypeId,
          subject: CertificateSubject(SubjectKind.organization, agencyOrgId),
        ),
      );
      await vm.load();
      expect(vm.state.dataOrNull!.subject?.title, 'Votre agence');
      expect(vm.state.dataOrNull!.typeId, guaranteeTypeId);
    });
  });

  group('CertificateFormViewModel — validation locale', () {
    test('signale tous les champs manquants sans rien envoyer', () async {
      final s = setup();
      final form = await creation(s);
      expect(await form.submit(), isNull);
      expect(form.fieldErrors.keys, containsAll(['type', 'subject', 'file']));
      expect(form.formError, 'Corrigez les champs signalés.');
      expect(s.server.writes, isEmpty);
    });

    test('le schéma du type exige ses champs, bornes et choix', () async {
      final s = setup();
      final types = await loadTypes(s);
      final form =
          CertificateFormViewModel(s.service, agencyOrgId, types, today)
            ..selectType(types.firstWhere((t) => t.id == dpeTypeId))
            ..selectSubject(leaseOption())
            ..attach(pdf());
      await form.submit();
      expect(form.errorOf('values.energy_class'), isNotNull);
      form.setValue('energy_class', 'Z');
      await form.submit();
      expect(form.errorOf('values.energy_class'), isNotNull);
      form.setValue('energy_class', 'B');
      expect(form.errorOf('values.energy_class'), isNull);

      final guarantee = types.firstWhere((t) => t.id == guaranteeTypeId);
      form.selectType(guarantee);
      form.setValue('guaranteed_amount', '12,5');
      await form.submit();
      expect(form.errorOf('values.guaranteed_amount'), isNotNull);
      form.setValue('guaranteed_amount', '-3');
      await form.submit();
      expect(form.errorOf('values.guaranteed_amount'), isNotNull);
      expect(s.server.writes, isEmpty);
    });

    test('une échéance avant l’émission est refusée', () async {
      final s = setup();
      final types = await loadTypes(s);
      final form = CertificateFormViewModel(
        s.service,
        agencyOrgId,
        types,
        today,
      );
      fillValid(form, types);
      form.setExpiresOn(DateTime(2026, 12, 1));
      await form.submit();
      expect(form.errorOf('expires_on'), isNotNull);
      expect(s.server.writes, isEmpty);
    });

    test('une référence de plus de 120 caractères est refusée', () async {
      final s = setup();
      final types = await loadTypes(s);
      final form = CertificateFormViewModel(
        s.service,
        agencyOrgId,
        types,
        today,
      );
      fillValid(form, types);
      form.setReference('x' * 121);
      await form.submit();
      expect(form.errorOf('reference'), isNotNull);
    });
  });

  group('CertificateFormViewModel — création', () {
    test(
      'envoie le fichier puis crée la pièce avec des valeurs typées',
      () async {
        final s = setup();
        final types = await loadTypes(s);
        final form = CertificateFormViewModel(
          s.service,
          agencyOrgId,
          types,
          today,
        );
        fillValid(form, types);
        form
          ..setReference(' DPE-2026-501 ')
          ..selectIssuer(
            SubjectOption(
              subject: CertificateSubject(SubjectKind.party, partyId),
              title: 'Édouard Gillet',
            ),
          );
        final saved = await form.submit();
        expect(saved?.id, '01a1ef81-7000-7000-8000-000000000031');
        expect(s.server.writes.map((c) => c.path), [
          '/org/$agencyOrgId/documents/files',
          '/org/$agencyOrgId/documents/certificates',
        ]);
        expect(s.server.lastJson, {
          'subject_type': 'lease',
          'subject_id': leaseId,
          'certificate_type_term_id': dpeTypeId,
          'reference': 'DPE-2026-501',
          'issuer_party_id': partyId,
          'issued_on': '2026-12-21',
          'values': {'energy_class': 'C'},
          'stored_file_id': uploadedFileId,
        });
        expect(form.busy, isFalse);
        expect(form.formError, isNull);
      },
    );

    test('un entier saisi avec des espaces est envoyé en nombre', () async {
      final s = setup();
      final types = await loadTypes(s);
      final form =
          CertificateFormViewModel(s.service, agencyOrgId, types, today)
            ..selectType(types.firstWhere((t) => t.id == guaranteeTypeId))
            ..selectSubject(SubjectOption.organization(agencyOrgId))
            ..setValue('guaranteed_amount', '110 000')
            ..attach(pdf());
      await form.submit();
      expect(
        (s.server.lastJson!['values']! as Map)['guaranteed_amount'],
        110000,
      );
    });

    test('affiche les erreurs 422 sous le champ concerné', () async {
      final s = setup();
      s.server.createResult = complianceProblem('problem_values_invalid', 422);
      final types = await loadTypes(s);
      final form = CertificateFormViewModel(
        s.service,
        agencyOrgId,
        types,
        today,
      );
      fillValid(form, types);
      expect(await form.submit(), isNull);
      expect(
        form.errorOf('values.energy_class'),
        contains('classe énergétique'),
      );
      expect(form.errorOf('expires_on'), contains('postérieure'));
      expect(form.formError, 'Corrigez les champs signalés.');
      form.setValue('energy_class', 'D');
      expect(form.errorOf('values.energy_class'), isNull);
      expect(form.errorOf('expires_on'), isNotNull);
    });

    test(
      'après un refus, le nouvel essai réutilise le fichier déjà envoyé',
      () async {
        final s = setup();
        s.server.createResult = complianceProblem(
          'problem_values_invalid',
          422,
        );
        final types = await loadTypes(s);
        final form = CertificateFormViewModel(
          s.service,
          agencyOrgId,
          types,
          today,
        );
        fillValid(form, types);
        await form.submit();
        s.server.createResult = null;
        expect(await form.submit(), isNotNull);
        expect(s.server.writesTo('/documents/files'), 1);
        expect(s.server.writesTo('/documents/certificates'), 2);
      },
    );

    test('un autre fichier est envoyé de nouveau', () async {
      final s = setup();
      s.server.createResult = complianceProblem('problem_values_invalid', 422);
      final types = await loadTypes(s);
      final form = CertificateFormViewModel(
        s.service,
        agencyOrgId,
        types,
        today,
      );
      fillValid(form, types);
      await form.submit();
      form.attach(Attachment.inspect(pdfBytes(4096), 'autre.pdf'));
      s.server.createResult = null;
      await form.submit();
      expect(s.server.writesTo('/documents/files'), 2);
    });

    test(
      'un fichier refusé par le serveur s’affiche sur le champ pièce',
      () async {
        final s = setup();
        s.server.uploadResult = complianceProblem(
          'problem_file_type_refused',
          422,
        );
        final types = await loadTypes(s);
        final form = CertificateFormViewModel(
          s.service,
          agencyOrgId,
          types,
          today,
        );
        fillValid(form, types);
        expect(await form.submit(), isNull);
        expect(form.formError, "Ce type de fichier n'est pas accepté ici.");
        expect(s.server.writesTo('/documents/certificates'), 0);
      },
    );

    test(
      'une coupure pendant l’enregistrement ne promet pas un échec net',
      () async {
        final s = setup();
        final api = FakeApiClient((call) {
          if (call.method == 'POST' && call.path.endsWith('/certificates')) {
            s.server.writes.add(call);
            return networkFailure();
          }
          return s.server.call(call);
        });
        final types = await loadTypes(s);
        final form = CertificateFormViewModel(
          ComplianceService(api),
          agencyOrgId,
          types,
          today,
        );
        fillValid(form, types);
        expect(await form.submit(), isNull);
        expect(form.formError, CertificateFormViewModel.uncertainCreation);
      },
    );

    test(
      'une coupure pendant l’envoi du fichier se réessaie normalement',
      () async {
        final s = setup();
        final api = FakeApiClient((call) {
          if (call.path.endsWith('/documents/files')) return networkFailure();
          return s.server.call(call);
        });
        final types = await loadTypes(s);
        final form = CertificateFormViewModel(
          ComplianceService(api),
          agencyOrgId,
          types,
          today,
        );
        fillValid(form, types);
        expect(await form.submit(), isNull);
        expect(
          form.formError,
          isNot(CertificateFormViewModel.uncertainCreation),
        );
        expect(form.formError, contains('Connexion'));
      },
    );

    test('une seconde soumission pendant l’envoi est ignorée', () async {
      final s = setup();
      final types = await loadTypes(s);
      final form = CertificateFormViewModel(
        s.service,
        agencyOrgId,
        types,
        today,
      );
      fillValid(form, types);
      final first = form.submit();
      expect(form.busy, isTrue);
      expect(await form.submit(), isNull);
      form.setReference('modifié pendant l’envoi');
      expect(form.reference, '');
      await first;
      expect(s.server.writesTo('/documents/certificates'), 1);
      expect(s.server.writesTo('/documents/files'), 1);
    });
  });

  group('CertificateFormViewModel — renouvellement', () {
    Future<CertificateFormViewModel> renewal(Setup s) async {
      final types = await loadTypes(s);
      final old = await s.service.certificate(agencyOrgId, dpeCertificateId);
      return CertificateFormViewModel(
        s.service,
        agencyOrgId,
        types,
        today,
        renewing: old,
        subject: leaseOption(),
      );
    }

    test(
      'préremplit type, référence et valeurs de la pièce remplacée',
      () async {
        final s = setup();
        final form = await renewal(s);
        expect(form.isRenewal, isTrue);
        expect(form.type?.id, dpeTypeId);
        expect(form.reference, 'DPE-2016-118');
        expect(form.valueOf('energy_class'), 'D');
        expect(form.valueOf('ghg_class'), 'C');
        expect(form.issuedOn, DateTime(2026, 12, 21));
        expect(form.expiresOn, isNull);
      },
    );

    test(
      'le justificatif est facultatif et rien ne reprend sujet ni type',
      () async {
        final s = setup();
        final form = await renewal(s);
        form.setValue('energy_class', 'B');
        final saved = await form.submit();
        expect(saved?.replacesId, dpeCertificateId);
        expect(
          s.server.writes.single.path,
          '/org/$agencyOrgId/documents/certificates/$dpeCertificateId/renew',
        );
        expect(s.server.lastJson, {
          'reference': 'DPE-2016-118',
          'issued_on': '2026-12-21',
          'values': {'energy_class': 'B', 'ghg_class': 'C'},
        });
      },
    );

    test('une pièce déjà remplacée (409) s’affiche en clair', () async {
      final s = setup();
      s.server.renewResult = complianceProblem('problem_already_replaced', 409);
      final form = await renewal(s);
      expect(await form.submit(), isNull);
      expect(form.formError, contains('déjà été remplacée'));
      expect(form.busy, isFalse);
    });

    test(
      'une coupure pendant un renouvellement reste un échec simple',
      () async {
        final s = setup();
        final api = FakeApiClient((call) {
          if (call.path.endsWith('/renew')) return networkFailure();
          return s.server.call(call);
        });
        final types = await loadTypes(s);
        final old = await s.service.certificate(agencyOrgId, dpeCertificateId);
        final form = CertificateFormViewModel(
          ComplianceService(api),
          agencyOrgId,
          types,
          today,
          renewing: old,
          subject: leaseOption(),
        );
        await form.submit();
        expect(
          form.formError,
          isNot(CertificateFormViewModel.uncertainCreation),
        );
      },
    );
  });

  test('l’état d’une pièce se range de la plus urgente à la plus saine', () {
    final order = [...CertificateState.values]
      ..sort((a, b) => a.urgency.compareTo(b.urgency));
    expect(order, [
      CertificateState.expired,
      CertificateState.toRenew,
      CertificateState.valid,
    ]);
  });
}
