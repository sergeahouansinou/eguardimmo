import 'dart:typed_data';

import 'package:eguardimmo/core/services/api_client.dart';
import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:eguardimmo/core/services/phone_launcher.dart';
import 'package:eguardimmo/core/services/url_opener.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/core/widgets/app_sheet.dart';
import 'package:eguardimmo/features/agency/suppliers/models/supplier_detail.dart';
import 'package:eguardimmo/features/agency/suppliers/models/supplier_party.dart';
import 'package:eguardimmo/features/agency/suppliers/models/supplier_profile.dart';
import 'package:eguardimmo/features/agency/suppliers/services/document_file_picker.dart';
import 'package:eguardimmo/features/agency/suppliers/services/supplier_documents_service.dart';
import 'package:eguardimmo/features/agency/suppliers/viewmodels/supplier_documents_viewmodel.dart';
import 'package:eguardimmo/features/agency/suppliers/widgets/certificate_form_sheet.dart';
import 'package:eguardimmo/features/agency/suppliers/widgets/supplier_info_tab.dart';
import 'package:eguardimmo/features/agency/suppliers/widgets/supplier_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/fixtures.dart';
import 'suppliers_api.dart';

class FakePhoneLauncher({var bool opens = true}) extends PhoneLauncher {
  final List<String> calls = [];
  final List<String> messages = [];

  @override
  Future<bool> call(String phone) async {
    calls.add(phone);
    return opens;
  }

  @override
  Future<bool> message(String phone) async {
    messages.add(phone);
    return opens;
  }
}

class FakeDocumentPicker([
  var PickedDocument? next,
  var DocumentRejected? refuse,
]) extends DocumentFilePicker {
  @override
  Future<PickedDocument?> pick() async {
    if (refuse case final rejected?) throw rejected;
    return next;
  }
}

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  required FakeApiClient api,
  FakeUrlOpener? opener,
  Size size = const Size(390, 1800),
}) async {
  await initializeDateFormatting('fr_FR');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: api),
        Provider<UrlOpener>.value(value: opener ?? FakeUrlOpener()),
        Provider<AppClock>.value(value: AppClock(read: () => Fixtures.today)),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('fr', 'FR'),
        supportedLocales: const [Locale('fr', 'FR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(body: Builder(builder: (context) => child)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

SupplierDetail _detail({SupplierContact? contact}) => SupplierDetail(
  profile: SupplierProfile.fromJson(
    supplierWith('supplier')['data']! as Map<String, Object?>,
  ),
  terms: const [],
  contact: contact,
);

SupplierContact _contact({String? phone, String? email}) => SupplierContact(
  partyId: partyId,
  name: 'x',
  kind: PartyKind.company,
  phone: phone,
  email: email,
);

Widget _infoTab(SupplierDetail detail, FakePhoneLauncher launcher) =>
    SingleChildScrollView(
      child: SupplierInfoTab(
        detail: detail,
        canWrite: true,
        busy: false,
        writeError: null,
        onAction: (_) {},
        onRetryContact: () {},
        phone: launcher,
      ),
    );

void main() {
  group('coordonnées', () {
    testWidgets('Appeler, SMS et Écrire passent par les lanceurs dédiés', (
      tester,
    ) async {
      final launcher = FakePhoneLauncher();
      final opener = FakeUrlOpener();
      await _pump(
        tester,
        _infoTab(
          _detail(
            contact: _contact(
              phone: '+22997000011',
              email: 'contact@plomberie-mobile.test',
            ),
          ),
          launcher,
        ),
        api: FakeApiClient((_) => null),
        opener: opener,
      );
      await tester.tap(find.text('Appeler'));
      await tester.tap(find.text('SMS'));
      await tester.tap(find.text('Écrire'));
      await tester.pumpAndSettle();
      expect(launcher.calls, ['+22997000011']);
      expect(launcher.messages, ['+22997000011']);
      expect(opener.opened.single.scheme, 'mailto');
      expect(opener.opened.single.path, 'contact@plomberie-mobile.test');
    });

    testWidgets('numéro refusé : « Numéro invalide », rien n\'est ouvert', (
      tester,
    ) async {
      final launcher = FakePhoneLauncher();
      await _pump(
        tester,
        _infoTab(_detail(contact: _contact(phone: '12')), launcher),
        api: FakeApiClient((_) => null),
      );
      await tester.tap(find.text('Appeler'));
      await tester.pump();
      expect(find.text('Numéro invalide'), findsOneWidget);
      expect(launcher.calls, isEmpty);
    });

    testWidgets('application indisponible : message explicite', (tester) async {
      final launcher = FakePhoneLauncher(opens: false);
      await _pump(
        tester,
        _infoTab(_detail(contact: _contact(phone: '+22997000011')), launcher),
        api: FakeApiClient((_) => null),
      );
      await tester.tap(find.text('Appeler'));
      await tester.pump();
      expect(
        find.text('Impossible d’ouvrir l’application du téléphone.'),
        findsOneWidget,
      );
    });
  });

  group('sélecteur de prestataire', () {
    PickedSupplier? picked;

    Future<SuppliersApi> open(
      WidgetTester tester, {
      SuppliersApi? server,
    }) async {
      picked = null;
      final api = server ?? SuppliersApi();
      await _pump(
        tester,
        ElevatedButton(
          onPressed: () async => picked = await showSupplierPicker(
            tester.element(find.byType(ElevatedButton)),
            organization: agencyOrgId,
            selectedPartyId: otherPartyId,
          ),
          child: const Text('Choisir'),
        ),
        api: FakeApiClient(api.call),
      );
      await tester.tap(find.text('Choisir'));
      await tester.pumpAndSettle();
      return api;
    }

    testWidgets('seuls les actifs sont proposés, choix renvoyé', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('Choisir un prestataire'), findsOneWidget);
      expect(find.text('[TEST] Plomberie D'), findsOneWidget);
      expect(find.text('[TEST] Plomberie Mobile'), findsNothing);
      await tester.tap(find.text('[TEST] Plomberie D'));
      await tester.pumpAndSettle();
      expect(picked?.partyId, otherPartyId);
      expect(picked?.profileId, otherProfileId);
      expect(picked?.name, '[TEST] Plomberie D');
      expect(picked?.preferred, isFalse);
    });

    testWidgets('« Afficher plus » et recherche sans accent ni casse', (
      tester,
    ) async {
      final server = SuppliersApi();
      final base = server.list! as Map<String, Object?>;
      final template = (base['data']! as List).last! as Map<String, Object?>;
      server.list = {
        ...base,
        'data': [
          for (var i = 1; i <= 25; i++)
            {
              ...template,
              'id':
                  '01a29876-0000-7000-8000-0000000000${i.toString().padLeft(2, '0')}',
              'party': {
                ...(template['party']! as Map<String, Object?>),
                'name': i == 7 ? 'Électricité Sow' : 'Prestataire $i',
              },
            },
        ],
      };
      await open(tester, server: server);
      expect(find.text('Afficher plus'), findsOneWidget);
      expect(find.text('Prestataire 25'), findsNothing);
      await tester.tap(find.text('Afficher plus'));
      await tester.pumpAndSettle();
      expect(find.text('Prestataire 25'), findsOneWidget);
      expect(find.text('Afficher plus'), findsNothing);

      await tester.enterText(find.byType(TextFormField), 'ELECTRICITE');
      await tester.pumpAndSettle();
      expect(find.text('Électricité Sow'), findsOneWidget);
      expect(find.text('Prestataire 25'), findsNothing);
    });

    testWidgets('aucun résultat : message explicite', (tester) async {
      await open(tester);
      await tester.enterText(find.byType(TextFormField), 'zzz');
      await tester.pumpAndSettle();
      expect(
        find.text('Aucun prestataire actif ne correspond à cette recherche.'),
        findsOneWidget,
      );
    });
  });

  group('feuille d\'ajout de pièce', () {
    final PickedDocument file = (
      bytes: Uint8List.fromList(List.filled(12, 0x25)),
      name: 'attestation.pdf',
      mimeType: 'application/pdf',
    );

    Future<(SuppliersApi, FakeApiClient)> open(
      WidgetTester tester,
      FakeDocumentPicker picker, {
      SuppliersApi? server,
    }) async {
      final api = server ?? SuppliersApi();
      final client = FakeApiClient(api.call);
      final viewModel = SupplierDocumentsViewModel(
        SupplierDocumentsService(client),
        agencyOrgId,
        partyId,
      );
      await viewModel.load();
      await _pump(
        tester,
        ElevatedButton(
          onPressed: () => showAppSheet<bool>(
            tester.element(find.byType(ElevatedButton)),
            builder: (_) =>
                CertificateFormSheet(viewModel: viewModel, picker: picker),
          ),
          child: const Text('Ajouter'),
        ),
        api: client,
      );
      await tester.tap(find.text('Ajouter'));
      await tester.pumpAndSettle();
      return (api, client);
    }

    testWidgets('fichier absent : signalé, aucune écriture', (tester) async {
      final (_, client) = await open(tester, FakeDocumentPicker());
      await tester.tap(find.text('Enregistrer le document'));
      await tester.pumpAndSettle();
      expect(find.text('Choisissez le fichier du document.'), findsOneWidget);
      expect(client.calls.where((call) => call.method == 'POST'), isEmpty);
    });

    testWidgets('fichier refusé : message du contrôle local', (tester) async {
      await open(
        tester,
        FakeDocumentPicker(
          null,
          const DocumentRejected(DocumentFilePicker.tooLarge),
        ),
      );
      await tester.tap(find.text('Choisir un fichier'));
      await tester.pumpAndSettle();
      expect(find.text('Ce fichier dépasse 10 Mo.'), findsOneWidget);
    });

    testWidgets('ajout valide : fichier puis pièce, feuille fermée', (
      tester,
    ) async {
      final (_, client) = await open(tester, FakeDocumentPicker(file));
      await tester.tap(find.text('Choisir un fichier'));
      await tester.pumpAndSettle();
      expect(find.text('attestation.pdf'), findsOneWidget);
      await tester.tap(find.text('Enregistrer le document'));
      await tester.pumpAndSettle();
      final posts = client.calls.where((call) => call.method == 'POST');
      expect(posts.map((call) => call.path), [
        '$orgPrefix/documents/files',
        '$orgPrefix/documents/certificates',
      ]);
      final body = posts.last.body! as Map;
      expect(body['certificate_type_term_id'], liabilityTypeId);
      expect(body['issued_on'], '2026-11-15');
      expect(body['expires_on'], isNull);
      expect(find.text('Ajouter un document'), findsNothing);
    });

    testWidgets('refus du serveur : erreur sous la date d\'échéance', (
      tester,
    ) async {
      final server = SuppliersApi()
        ..failures['POST /documents/certificates'] = [
          supplierProblem('problem_certificate_invalid', status: 422),
        ];
      await open(tester, FakeDocumentPicker(file), server: server);
      await tester.tap(find.text('Choisir un fichier'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enregistrer le document'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('doit être une date postérieure'),
        findsOneWidget,
      );
      expect(find.text('Ajouter un document'), findsOneWidget);
    });
  });
}
