import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/features/agency/suppliers/models/supplier_certificate.dart';
import 'package:eguardimmo/features/agency/suppliers/models/supplier_party.dart';
import 'package:eguardimmo/features/agency/suppliers/models/supplier_profile.dart';
import 'package:eguardimmo/features/agency/suppliers/services/document_file_picker.dart';
import 'package:eguardimmo/features/agency/suppliers/services/supplier_documents_service.dart';
import 'package:eguardimmo/features/agency/suppliers/services/supplier_parties_service.dart';
import 'package:eguardimmo/features/agency/suppliers/services/suppliers_service.dart';
import 'package:eguardimmo/features/agency/suppliers/viewmodels/supplier_detail_viewmodel.dart';
import 'package:eguardimmo/features/agency/suppliers/viewmodels/supplier_documents_viewmodel.dart';
import 'package:eguardimmo/features/agency/suppliers/viewmodels/supplier_form_viewmodel.dart';
import 'package:eguardimmo/features/agency/suppliers/viewmodels/suppliers_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/fakes.dart';
import 'suppliers_api.dart';

const _party = NewParty(
  kind: PartyKind.company,
  companyName: '[TEST] Plomberie Mobile',
  email: 'contact@plomberie-mobile.test',
  phone: '+22997000011',
  line1: '12 rue des Artisans',
  postalCode: '01000',
  city: 'Cotonou',
  country: 'BJ',
);

const _input = SupplierInput(
  tradeTermIds: [plumbingId],
  preferred: true,
  paymentTermsDays: 30,
  internalNote: 'Intervient sous 24 h.',
);

(FakeApiClient, SuppliersApi) _client() {
  final server = SuppliersApi();
  return (FakeApiClient(server.call), server);
}

SupplierFormViewModel _form(FakeApiClient api, {SupplierProfile? editing}) =>
    SupplierFormViewModel(
      SuppliersService(api),
      SupplierPartiesService(api),
      agencyOrgId,
      editing: editing,
    );

List<RecordedCall> _writes(FakeApiClient api) =>
    api.calls.where((call) => call.method != 'GET').toList();

SupplierProfile _profile({String status = 'active'}) =>
    SupplierProfile.fromJson(
      supplierWith('supplier', status: status)['data']! as Map<String, Object?>,
    );

void main() {
  group('lecture', () {
    test('statut : filtre serveur, sans filtre pour « Tous »', () async {
      final (api, _) = _client();
      final viewModel = SuppliersViewModel(SuppliersService(api), agencyOrgId);
      await viewModel.load();
      await viewModel.select(SupplierFilter.suspended);
      final lists = api.calls.where((c) => c.path == '$orgPrefix/suppliers');
      expect(lists.first.query?.containsKey('status'), isFalse);
      expect(lists.last.query?['status'], 'suspended');
    });

    test('fiche : coordonnées illisibles, le reste s\'affiche', () async {
      final (api, server) = _client();
      server.failures['GET /parties/$partyId'] = [
        supplierProblem('problem_supplier_exists', status: 500),
      ];
      final viewModel = SupplierDetailViewModel(
        SuppliersService(api),
        SupplierPartiesService(api),
        agencyOrgId,
        profileId,
      );
      await viewModel.load();
      final detail = viewModel.state.dataOrNull!;
      expect(detail.profile.name, '[TEST] Plomberie Mobile');
      expect(detail.contact, isNull);
      expect(detail.contactError, isNotNull);
    });
  });

  group('création', () {
    test('partie créée puis profil : deux corps, dans cet ordre', () async {
      final (api, _) = _client();
      final viewModel = _form(api);
      await viewModel.load();
      final result = await viewModel.create(newParty: _party, input: _input);
      expect(result, isA<WriteDone>());
      final writes = _writes(api);
      expect(writes.map((call) => '${call.method} ${call.path}'), [
        'POST $orgPrefix/parties',
        'POST $orgPrefix/suppliers',
      ]);
      expect(writes.first.body, _party.toBody(allowDuplicate: false));
      expect(writes.last.body, {
        'party_id': partyId,
        'trade_term_ids': [plumbingId],
        'preferred': true,
        'payment_terms_days': 30,
        'internal_note': 'Intervient sous 24 h.',
      });
      expect(viewModel.saved?.id, profileId);
    });

    test('partie existante : seul le profil est créé', () async {
      final (api, _) = _client();
      final viewModel = _form(api);
      await viewModel.load();
      const hit = PartyHit(
        id: partyId,
        name: '[TEST] Plomberie Mobile',
        kind: PartyKind.company,
        anonymized: false,
      );
      await viewModel.create(existing: hit, input: _input);
      expect(_writes(api).map((call) => call.path), ['$orgPrefix/suppliers']);
      expect((_writes(api).single.body! as Map)['party_id'], partyId);
    });

    test(
      'profil refusé : la partie créée n\'est pas recréée à la reprise',
      () async {
        final (api, server) = _client();
        server.failures['POST /suppliers'] = [
          supplierProblem('problem_supplier_invalid', status: 422),
        ];
        final viewModel = _form(api);
        await viewModel.load();
        final first = await viewModel.create(newParty: _party, input: _input);
        expect(first, isA<WriteRefused>());
        expect(
          (first as WriteRefused).fieldErrors['payment_terms_days'],
          isNotEmpty,
        );
        expect(viewModel.createdParty?.partyId, partyId);

        final second = await viewModel.create(newParty: _party, input: _input);
        expect(second, isA<WriteDone>());
        final partyPosts = _writes(api)
            .where((call) => call.path == '$orgPrefix/parties');
        expect(partyPosts, hasLength(1));
        expect(
          _writes(api).where((call) => call.path == '$orgPrefix/suppliers'),
          hasLength(2),
        );
      },
    );

    test(
      'doublon possible : 409 signalé, renvoi avec allow_duplicate',
      () async {
        final (api, server) = _client();
        server.failures['POST /parties'] = [
          supplierProblem('problem_party_duplicate', status: 409),
        ];
        final viewModel = _form(api);
        await viewModel.load();
        final first = await viewModel.create(newParty: _party, input: _input);
        expect(first, isA<WriteRefused>());
        expect((first as WriteRefused).status, 409);
        expect(viewModel.possibleDuplicate, isTrue);
        expect(viewModel.createdParty, isNull);

        final second = await viewModel.create(
          newParty: _party,
          input: _input,
          allowDuplicate: true,
        );
        expect(second, isA<WriteDone>());
        expect(viewModel.possibleDuplicate, isFalse);
        final partyPosts = _writes(api)
            .where((call) => call.path == '$orgPrefix/parties')
            .toList();
        expect(partyPosts.last.body, _party.toBody(allowDuplicate: true));
      },
    );

    test('contact invalide : erreur de champ du serveur conservée', () async {
      final (api, server) = _client();
      server.failures['POST /parties'] = [
        supplierProblem('problem_party_invalid', status: 422),
      ];
      final viewModel = _form(api);
      await viewModel.load();
      final result = await viewModel.create(newParty: _party, input: _input);
      expect(result, isA<WriteRefused>());
      expect((result as WriteRefused).fieldErrors, contains('company_name'));
      expect(_writes(api), hasLength(1));
    });

    test('prestataire déjà existant : 409 affiché tel quel', () async {
      final (api, server) = _client();
      server.failures['POST /suppliers'] = [
        supplierProblem('problem_supplier_exists', status: 409),
      ];
      final viewModel = _form(api);
      await viewModel.load();
      const hit = PartyHit(
        id: partyId,
        name: 'x',
        kind: PartyKind.company,
        anonymized: false,
      );
      final result = await viewModel.create(existing: hit, input: _input);
      expect((result as WriteRefused).message, 'Ce prestataire existe déjà.');
      expect(viewModel.possibleDuplicate, isFalse);
    });
  });

  group('modification et statut', () {
    test('PATCH complet : tous les champs, y compris ceux inchangés', () async {
      final (api, _) = _client();
      final viewModel = _form(api, editing: _profile());
      await viewModel.load();
      const edited = SupplierInput(
        tradeTermIds: [plumbingId],
        preferred: false,
        paymentTermsDays: 45,
        internalNote: 'Facturation par virement.',
      );
      final result = await viewModel.update(edited);
      expect(result, isA<WriteDone>());
      final call = _writes(api).single;
      expect(call.method, 'PATCH');
      expect(call.path, '$orgPrefix/suppliers/$profileId');
      expect(call.body, edited.toBody());
      expect(viewModel.saved?.lockVersion, 2);
    });

    for (final (action, status, from) in [
      (SupplierAction.suspend, 'suspended', 'active'),
      (SupplierAction.activate, 'active', 'suspended'),
      (SupplierAction.archive, 'archived', 'active'),
    ]) {
      test('${action.path} : POST sans corps, profil remplacé', () async {
        final (api, server) = _client();
        server.detail = supplierWith('supplier', status: from);
        final viewModel = SupplierDetailViewModel(
          SuppliersService(api),
          SupplierPartiesService(api),
          agencyOrgId,
          profileId,
        );
        await viewModel.load();
        final result = await viewModel.changeStatus(action);
        expect(result, isA<WriteDone>());
        final call = _writes(api).single;
        expect(call.method, 'POST');
        expect(call.path, '$orgPrefix/suppliers/$profileId/${action.path}');
        expect(call.body, isNull);
        expect(viewModel.state.dataOrNull!.profile.status.key, status);
      });
    }

    test('archivé réactivé : le 409 du serveur est remonté', () async {
      final (api, server) = _client();
      server.detail = supplierWith('supplier', status: 'archived');
      server.failures['POST /suppliers/$profileId/activate'] = [
        supplierProblem('problem_supplier_archived', status: 409),
      ];
      final viewModel = SupplierDetailViewModel(
        SuppliersService(api),
        SupplierPartiesService(api),
        agencyOrgId,
        profileId,
      );
      await viewModel.load();
      final result = await viewModel.changeStatus(SupplierAction.activate);
      expect(result, isA<WriteRefused>());
      expect((result as WriteRefused).status, 409);
    });
  });

  group('documents', () {
    final bytes = Uint8List.fromList([
      0x25,
      0x50,
      0x44,
      0x46,
      0x2d,
      1,
      2,
      3,
      4,
      5,
    ]);
    final PickedDocument file = (
      bytes: bytes,
      name: 'attestation-rc-pro.pdf',
      mimeType: 'application/pdf',
    );

    SupplierDocumentsViewModel viewModel(FakeApiClient api) =>
        SupplierDocumentsViewModel(
          SupplierDocumentsService(api),
          agencyOrgId,
          partyId,
        );

    test('liste : pièces de la partie, types sans schéma spécifique', () async {
      final (api, _) = _client();
      final documents = viewModel(api);
      await documents.load();
      final data = documents.state.dataOrNull!;
      expect(data.certificates, hasLength(3));
      expect(data.types, hasLength(10));
      final call = api.calls.firstWhere(
        (c) => c.path == '$orgPrefix/documents/certificates',
      );
      expect(call.query?['subject_type'], 'party');
      expect(call.query?['subject_id'], partyId);
    });

    test('ajout : fichier déposé puis pièce rattachée à ce fichier', () async {
      final (api, _) = _client();
      final documents = viewModel(api);
      await documents.load();
      final result = await documents.add(
        liabilityTypeId,
        CertificateInput(
          issuedOn: DateTime(2026, 11, 1),
          expiresOn: DateTime(2027, 10, 31),
          reference: 'RC-2026-118',
        ),
        file,
      );
      expect(result, isA<WriteDone>());
      final writes = _writes(api);
      expect(writes.map((call) => call.path), [
        '$orgPrefix/documents/files',
        '$orgPrefix/documents/certificates',
      ]);
      final form = writes.first.body! as FormData;
      final fields = {for (final f in form.fields) f.key: f.value};
      expect(fields, {
        'category': 'certificate',
        'subject_type': 'party',
        'subject_id': partyId,
      });
      expect(form.files.single.value.filename, 'attestation-rc-pro.pdf');
      expect(writes.last.body, {
        'subject_type': 'party',
        'subject_id': partyId,
        'certificate_type_term_id': liabilityTypeId,
        'issued_on': '2026-11-01',
        'expires_on': '2027-10-31',
        'reference': 'RC-2026-118',
        'stored_file_id': '01a29879-0680-71f5-bfa5-4b5c67e0eaa3',
      });
    });

    test('pièce refusée : le fichier n\'est pas redéposé au renvoi', () async {
      final (api, server) = _client();
      server.failures['POST /documents/certificates'] = [
        supplierProblem('problem_certificate_invalid', status: 422),
      ];
      final documents = viewModel(api);
      await documents.load();
      final input = CertificateInput(
        issuedOn: DateTime(2026, 11, 1),
        expiresOn: DateTime(2026, 10, 1),
      );
      final first = await documents.add(liabilityTypeId, input, file);
      expect(first, isA<WriteRefused>());
      expect((first as WriteRefused).fieldErrors, contains('expires_on'));
      final second = await documents.add(liabilityTypeId, input, file);
      expect(second, isA<WriteDone>());
      final uploads = _writes(api)
          .where((call) => call.path == '$orgPrefix/documents/files');
      expect(uploads, hasLength(1));
    });

    test('renouvellement : POST /renew avec le nouveau fichier', () async {
      final (api, _) = _client();
      final documents = viewModel(api);
      await documents.load();
      final certificate = documents.state.dataOrNull!.certificates.last;
      final result = await documents.renew(
        certificate,
        CertificateInput(
          issuedOn: DateTime(2026, 12, 1),
          expiresOn: DateTime(2027, 11, 30),
        ),
        file,
      );
      expect(result, isA<WriteDone>());
      final call = _writes(api).last;
      expect(
        call.path,
        '$orgPrefix/documents/certificates/${certificate.id}/renew',
      );
      expect((call.body! as Map)['stored_file_id'], isNotNull);
      expect((call.body! as Map)['issued_on'], '2026-12-01');
    });

    test('fichier : type lu dans les octets, pas dans le nom', () {
      expect(
        () => DocumentFilePicker.classify(
          Uint8List.fromList([1, 2, 3, 4]),
          'faux.pdf',
        ),
        throwsA(isA<DocumentRejected>()),
      );
      expect(DocumentFilePicker.classify(bytes, 'scan').name, 'scan.pdf');
      expect(
        () => DocumentFilePicker.classify(
          Uint8List(DocumentFilePicker.maxBytes + 1),
          'gros.pdf',
        ),
        throwsA(isA<DocumentRejected>()),
      );
    });
  });
}
