import 'dart:async';

import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:eguardimmo/core/services/file_rejected_exception.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/features/agency/documents/models/library_document.dart';
import 'package:eguardimmo/features/agency/documents/services/agency_documents_service.dart';
import 'package:eguardimmo/features/agency/documents/services/document_file_picker.dart';
import 'package:eguardimmo/features/agency/documents/services/subject_search_service.dart';
import 'package:eguardimmo/features/agency/documents/viewmodels/deposit_viewmodel.dart';
import 'package:eguardimmo/features/agency/documents/widgets/document_upload_sheet.dart';
import 'package:eguardimmo/features/agency/org_ui/ag_fields.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/fixtures.dart';
import 'support/documents_api.dart';
import 'support/fake_platform_file.dart';

class _Rig({
  required final DocumentsApi server,
  required final Future<LibraryDocument?> Function() open,
}) {}

Future<_Rig> _pump(
  WidgetTester tester, {
  PlatformPick? file,
  DocumentsApi? server,
  Size size = const Size(390, 900),
  double textScale = 1,
}) async {
  await initializeDateFormatting('fr_FR');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final api = server ?? DocumentsApi();
  final fake = FakeApiClient(api.call);
  final service = AgencyDocumentsService(fake);
  late BuildContext context;
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('fr', 'FR'),
      supportedLocales: const [Locale('fr', 'FR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Builder(
        builder: (c) {
          context = c;
          return const Scaffold(body: SizedBox());
        },
      ),
    ),
  );
  Future<LibraryDocument?> open() {
    final deposit = DepositViewModel(service, agencyOrgId);
    return showDocumentUpload(
      context,
      deposit: deposit,
      picker: DocumentFilePicker(pick: file),
      subjects: SubjectSearchService(fake),
      clock: AppClock(read: () => Fixtures.today),
    );
  }

  return _Rig(server: api, open: open);
}

Future<void> _tap(WidgetTester tester, String text) async {
  final finder = find.text(text).last;
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _category(WidgetTester tester, String label) async {
  final field = find.byWidgetPredicate(
    (w) => w is AgPickerField && w.semanticLabel == 'Catégorie',
  );
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('feuille : champs, catégories et placeholders concrets', (
    tester,
  ) async {
    final rig = await _pump(tester);
    unawaited(rig.open());
    await tester.pumpAndSettle();
    expect(find.text('Ajouter un document'), findsOneWidget);
    expect(find.text('Choisir un fichier'), findsOneWidget);
    await tester.tap(find.text('Autres'));
    await tester.pumpAndSettle();
    expect(find.text('Autres'), findsNWidgets(2));
    for (final label in ['Mandats', 'Baux', 'Diagnostics', 'Photos']) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.tap(find.text('Autres').last);
    await tester.pumpAndSettle();
    expect(find.text('Ex. Mandat de gestion Les Tilleuls'), findsOneWidget);
    expect(find.text('Ex. 31 déc. 2036'), findsOneWidget);
  });

  testWidgets('sans fichier : message, aucune écriture', (tester) async {
    final rig = await _pump(tester);
    unawaited(rig.open());
    await tester.pumpAndSettle();
    await _tap(tester, 'Ajouter');
    expect(find.text('Sélectionnez un fichier.'), findsOneWidget);
    expect(rig.server.writes, isEmpty);
  });

  testWidgets('envoi nominal : multipart complet et document renvoyé', (
    tester,
  ) async {
    final rig = await _pump(
      tester,
      file: () async => FakePlatformFile('Diagnostic gaz.pdf', pdfBytes()),
    );
    final result = rig.open();
    await tester.pumpAndSettle();
    await _tap(tester, 'Choisir un fichier');
    expect(find.textContaining('Diagnostic gaz.pdf'), findsOneWidget);
    await _category(tester, 'Diagnostics');
    await _tap(tester, 'Ajouter');
    final created = await result;
    expect(created?.file.name, 'Diagnostic gaz.pdf');
    final write = rig.server.writes.single;
    expect(write.method, 'POST');
    expect(write.path, '/org/$agencyOrgId/documents/library');
    expect(find.text('Ajouter un document'), findsNothing);
  });

  testWidgets('catégorie Baux : un rattachement est exigé', (tester) async {
    final rig = await _pump(
      tester,
      file: () async => FakePlatformFile('Bail.pdf', pdfBytes()),
    );
    unawaited(rig.open());
    await tester.pumpAndSettle();
    await _tap(tester, 'Choisir un fichier');
    await _category(tester, 'Baux');
    expect(find.text('Choisir un bail'), findsOneWidget);
    await _tap(tester, 'Ajouter');
    expect(find.text('Ajouter un document'), findsOneWidget);
    expect(rig.server.writes, isEmpty);
  });

  testWidgets('fichier refusé par le sélecteur : message affiché', (
    tester,
  ) async {
    final rig = await _pump(
      tester,
      file: () async => throw const FileRejectedException('Fichier illisible.'),
    );
    unawaited(rig.open());
    await tester.pumpAndSettle();
    await _tap(tester, 'Choisir un fichier');
    expect(find.text('Fichier illisible.'), findsOneWidget);
    expect(rig.server.writes, isEmpty);
  });

  testWidgets('refus du serveur : message, feuille conservée', (tester) async {
    final api = DocumentsApi()
      ..uploadResult = documentsProblem('problem_role_forbidden', 403);
    final rig = await _pump(
      tester,
      server: api,
      file: () async => FakePlatformFile('Diagnostic gaz.pdf', pdfBytes()),
    );
    unawaited(rig.open());
    await tester.pumpAndSettle();
    await _tap(tester, 'Choisir un fichier');
    await _category(tester, 'Diagnostics');
    await _tap(tester, 'Ajouter');
    expect(find.text('Votre rôle ne permet pas cette action.'), findsOneWidget);
    expect(find.text('Ajouter un document'), findsOneWidget);
  });

  testWidgets('annuler ferme la feuille sans écrire', (tester) async {
    final rig = await _pump(tester);
    final result = rig.open();
    await tester.pumpAndSettle();
    await _tap(tester, 'Annuler');
    expect(await result, isNull);
    expect(rig.server.writes, isEmpty);
  });

  for (final (label, size, scale) in [
    ('320 px', const Size(320, 700), 1.0),
    ('texte à 200 %', const Size(390, 800), 2.0),
  ]) {
    testWidgets('aucun débordement : $label', (tester) async {
      final rig = await _pump(
        tester,
        size: size,
        textScale: scale,
        file: () async => FakePlatformFile('Diagnostic gaz.pdf', pdfBytes()),
      );
      unawaited(rig.open());
      await tester.pumpAndSettle();
      await _tap(tester, 'Choisir un fichier');
      expect(tester.takeException(), isNull);
    });
  }
}
