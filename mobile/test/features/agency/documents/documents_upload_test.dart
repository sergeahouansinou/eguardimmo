import 'dart:typed_data';

import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:eguardimmo/core/services/file_rejected_exception.dart';
import 'package:eguardimmo/core/services/photo_picker.dart';
import 'package:eguardimmo/features/agency/documents/models/document_kinds.dart';
import 'package:eguardimmo/features/agency/documents/models/subject_option.dart';
import 'package:eguardimmo/features/agency/forms/select_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import 'support/documents_api.dart';
import 'support/documents_harness.dart';
import 'support/fake_platform_file.dart';
import 'support/upload_harness.dart';

Map<String, String> _fields(DocumentsApi api) => {
  for (final field in api.lastUpload!.fields) field.key: field.value,
};

Future<void> _send(WidgetTester tester) async {
  await tester.tap(find.text('Envoyer'));
  await tester.pumpAndSettle();
}

Finder get _nameField => find.byType(TextFormField).at(0);

Finder get _descriptionField => find.byType(TextFormField).at(1);

Future<UploadRig> _withPdf(
  WidgetTester tester, {
  DocumentsApi? server,
  SubjectOption? subject,
  Size size = const Size(390, 1800),
  double textScale = 1,
}) async {
  final rig = await pumpUpload(
    tester,
    server: server,
    subject: subject,
    size: size,
    textScale: textScale,
    file: () async => FakePlatformFile('Diagnostic.pdf', pdfBytes()),
  );
  await tapText(tester, 'Fichiers');
  return rig;
}

class _ThrowingPicker() implements PhotoPicker {
  @override
  Future<PickedPhoto?> pick(PhotoSource source, {double maxDimension = 2048}) =>
      throw Exception('permission refusée');
}

Future<void> _choose<T>(WidgetTester tester, String label) async {
  final field = find.byType(SelectField<T>);
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('dépôt nominal : multipart complet et retour au parent', (
    tester,
  ) async {
    final rig = await _withPdf(tester);
    expect(find.text('Diagnostic.pdf'), findsOneWidget);
    expect(
      tester.widget<TextFormField>(_nameField).controller!.text,
      'Diagnostic',
    );
    await _choose<LibraryKind>(tester, 'Diagnostic');
    await tester.enterText(_nameField, 'Diagnostic gaz');
    await tester.enterText(_descriptionField, 'Contrôle annuel');
    await _send(tester);
    final fields = _fields(rig.server);
    expect(fields['kind'], 'diagnostic');
    expect(fields['display_name'], 'Diagnostic gaz');
    expect(fields['description'], 'Contrôle annuel');
    expect(fields.containsKey('subject_type'), isFalse);
    expect(fields.containsKey('retention_until'), isFalse);
    final file = rig.server.lastUpload!.files.single;
    expect(file.key, 'file');
    expect(file.value.filename, 'Diagnostic.pdf');
    expect(file.value.contentType.toString(), 'application/pdf');
    expect(await rig.result, true);
    await tester.pump(const Duration(seconds: 1));
    expect(
      find.text(
        'Document déposé : consultable dès la fin de l’analyse antivirus',
      ),
      findsOneWidget,
    );
  });

  testWidgets('photo de l’appareil : PNG reconnu par ses octets', (
    tester,
  ) async {
    final rig = await pumpUpload(
      tester,
      photoPicker: FakePhotoPicker((bytes: tinyPng, name: 'IMG_0042.jpg')),
    );
    await tapText(tester, 'Appareil photo');
    await _send(tester);
    final file = rig.server.lastUpload!.files.single.value;
    expect(file.filename, 'IMG_0042.png');
    expect(file.contentType.toString(), 'image/png');
  });

  testWidgets('autorisation caméra refusée : message clair, aucun envoi', (
    tester,
  ) async {
    final rig = await pumpUpload(tester, photoPicker: _ThrowingPicker());
    await tapText(tester, 'Appareil photo');
    expect(find.textContaining('Vérifiez les autorisations'), findsOneWidget);
    expect(rig.server.writes, isEmpty);
  });

  testWidgets('fichier d’un type refusé : contrôle avant tout envoi', (
    tester,
  ) async {
    final rig = await pumpUpload(
      tester,
      file: () async =>
          FakePlatformFile('note.pdf', Uint8List.fromList('bonjour'.codeUnits)),
    );
    await tapText(tester, 'Fichiers');
    expect(
      find.textContaining(
        'Format non accepté : déposez un fichier PDF, JPEG, PNG ou WebP.',
      ),
      findsOneWidget,
    );
    await _send(tester);
    expect(find.text('Choisissez le fichier à déposer.'), findsOneWidget);
    expect(rig.server.writes, isEmpty);
  });

  testWidgets('fichier trop gros : refusé avant lecture puis après lecture', (
    tester,
  ) async {
    final heavy = FakePlatformFile(
      'scan.pdf',
      pdfBytes(),
      declaredSize: 12 * 1024 * 1024,
    );
    final rig = await pumpUpload(tester, file: () async => heavy);
    await tapText(tester, 'Fichiers');
    expect(
      find.textContaining(
        'Ce fichier pèse 12 Mo ; la taille maximale est de 10 Mo.',
      ),
      findsOneWidget,
    );
    expect(heavy.read, isFalse);
    expect(rig.server.writes, isEmpty);

    final big = Uint8List(10 * 1024 * 1024 + 1)
      ..setRange(0, 5, [0x25, 0x50, 0x44, 0x46, 0x2D]);
    final unsure = await pumpUpload(
      tester,
      file: () async => FakePlatformFile('énorme.pdf', big),
    );
    await tapText(tester, 'Fichiers');
    expect(
      find.textContaining('la taille maximale est de 10 Mo'),
      findsOneWidget,
    );
    expect(unsure.server.writes, isEmpty);
  });

  testWidgets('sélecteur en échec : message, aucun fichier retenu', (
    tester,
  ) async {
    await pumpUpload(
      tester,
      file: () async => throw const FileRejectedException('Fichier illisible.'),
    );
    await tapText(tester, 'Fichiers');
    expect(find.text('Fichier illisible.'), findsOneWidget);
  });

  testWidgets('nature « Bail » : bail imposé, choisi par recherche', (
    tester,
  ) async {
    final rig = await _withPdf(tester);
    await _choose<LibraryKind>(tester, 'Bail');
    expect(find.text('Rattachement (obligatoire)'), findsOneWidget);
    await _send(tester);
    expect(
      find.text('Cette nature impose de choisir un bail.'),
      findsOneWidget,
    );
    expect(rig.server.writes, isEmpty);

    await tapText(tester, 'Choisir le bail');
    expect(find.text('BL-2026-76772'), findsOneWidget);
    expect(find.text('Édouard Gillet, Léa Gillet'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'BL-2026');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(rig.server.searchQueries.last['q'], 'BL-2026');
    await tapText(tester, 'BL-2026-76772');
    expect(find.text('Bail · BL-2026-76772'), findsOneWidget);
    await _send(tester);
    final fields = _fields(rig.server);
    expect(fields['kind'], 'lease');
    expect(fields['subject_type'], 'lease');
    expect(fields['subject_id'], leaseId);
  });

  testWidgets('changer de nature retire un rattachement devenu incompatible', (
    tester,
  ) async {
    await _withPdf(
      tester,
      subject: const SubjectOption(
        type: SubjectType.unit,
        id: unitId,
        label: 'Résidence Roy · LOT-28755',
      ),
    );
    expect(find.text('Lot · Résidence Roy · LOT-28755'), findsOneWidget);
    await _choose<LibraryKind>(tester, 'Mandat');
    expect(find.text('Lot · Résidence Roy · LOT-28755'), findsNothing);
    expect(find.text('Choisir le mandat'), findsOneWidget);
  });

  testWidgets('rattachement prérempli (dossier) et conservation datée', (
    tester,
  ) async {
    final rig = await _withPdf(
      tester,
      subject: const SubjectOption(
        type: SubjectType.unit,
        id: unitId,
        label: 'Résidence Roy · LOT-28755',
      ),
    );
    await tapText(tester, 'Choisir une date');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Jusqu’au'), findsOneWidget);
    await _send(tester);
    final fields = _fields(rig.server);
    expect(fields['subject_type'], 'unit');
    expect(fields['subject_id'], unitId);
    expect(fields['retention_until'], '2027-11-15');
  });

  testWidgets('« Toute l’agence » rattache à l’organisation', (tester) async {
    final rig = await _withPdf(tester);
    await _choose<SubjectType>(tester, 'Toute l’agence');
    await _send(tester);
    final fields = _fields(rig.server);
    expect(fields['subject_type'], 'organization');
    expect(fields['subject_id'], isNotEmpty);
  });

  testWidgets('422 par champ : erreurs sous les champs, brouillon conservé', (
    tester,
  ) async {
    final api = DocumentsApi()
      ..uploadResult = documentsProblem('problem_validation', 422);
    final rig = await _withPdf(tester, server: api);
    await tester.enterText(_nameField, 'Un nom');
    await _send(tester);
    expect(
      find.text('Le champ display name ne peut pas dépasser 120 caractères.'),
      findsNWidgets(2),
    );
    expect(
      find.textContaining('doit être une date postérieure à aujourd'),
      findsOneWidget,
    );
    expect(find.text('Diagnostic.pdf'), findsOneWidget);
    expect(tester.widget<TextFormField>(_nameField).controller!.text, 'Un nom');

    await tester.enterText(_nameField, 'Un autre nom');
    await tester.pumpAndSettle();
    expect(
      find.text('Le champ display name ne peut pas dépasser 120 caractères.'),
      findsOneWidget,
    );
    api.uploadResult = null;
    await _send(tester);
    expect(api.writes, hasLength(2));
    expect(await rig.result, true);
  });

  for (final (name, status) in [
    ('problem_file_type_refused', 422),
    ('problem_file_unsafe', 422),
    ('problem_kind_subject_mismatch', 422),
    ('problem_subject_not_found', 404),
    ('problem_role_forbidden', 403),
  ]) {
    testWidgets(
      'refus du serveur « $name » : message affiché, brouillon gardé',
      (tester) async {
        final api = DocumentsApi()
          ..uploadResult = documentsProblem(name, status);
        await _withPdf(tester, server: api);
        await _send(tester);
        final message = (documentsProblem(name, status)).message;
        expect(find.text(message), findsOneWidget);
        expect(find.text('Diagnostic.pdf'), findsOneWidget);
      },
    );
  }

  testWidgets('fichier trop gros pour le serveur (413)', (tester) async {
    final api = DocumentsApi()
      ..uploadResult = const ApiException(
        statusCode: 413,
        message: 'Une erreur est survenue (code 413).',
      );
    await _withPdf(tester, server: api);
    await _send(tester);
    expect(
      find.text(
        'Le serveur refuse ce fichier : il est trop volumineux (10 Mo au maximum).',
      ),
      findsOneWidget,
    );
  });

  testWidgets('trop de requêtes (429) : attente annoncée', (tester) async {
    final api = DocumentsApi()
      ..uploadResult = const ApiException(
        statusCode: 429,
        message: 'Trop de dépôts.',
        retryAfterSeconds: 30,
      );
    await _withPdf(tester, server: api);
    await _send(tester);
    expect(find.text('Trop de dépôts. Réessayez dans 30 s.'), findsOneWidget);
  });

  testWidgets('réseau coupé : le résultat est incertain, le dit', (
    tester,
  ) async {
    final api = DocumentsApi()..uploadResult = networkFailure();
    await _withPdf(tester, server: api);
    await _send(tester);
    expect(find.textContaining('Connexion impossible'), findsOneWidget);
    expect(find.textContaining('Le dépôt a peut-être abouti'), findsOneWidget);
  });

  testWidgets('comptable : dépôt désactivé', (tester) async {
    final api = DocumentsApi()..roles = 'agency/roles_accountant';
    final rig = await _withPdf(tester, server: api);
    expect(find.textContaining('Lecture seule'), findsOneWidget);
    await _send(tester);
    expect(rig.server.writes, isEmpty);
  });

  for (final width in [320.0, 375.0]) {
    testWidgets('aucun débordement à ${width.toInt()} px, texte agrandi', (
      tester,
    ) async {
      await _withPdf(
        tester,
        size: Size(width, 900),
        textScale: 1.3,
        subject: const SubjectOption(
          type: SubjectType.unit,
          id: unitId,
          label: 'Résidence des Grands Chênes · LOT-28755-BIS',
        ),
      );
      await tester.scrollUntilVisible(
        find.text('Choisir une date'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
