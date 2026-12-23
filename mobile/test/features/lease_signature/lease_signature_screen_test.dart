import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../account/security_backend.dart' show settle, typeInto;
import 'signature_backend.dart';

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label).first);
  await tester.pump();
  await tester.tap(find.text(label).first);
  await settle(tester);
}

Future<void> _tapSign(WidgetTester tester) async {
  await tester.tap(find.text('Signer le document').last);
  await settle(tester);
}

Future<void> _fillAndSign(WidgetTester tester) async {
  await _tap(tester, 'Touchez ici pour signer');
  await _tap(
    tester,
    'Je certifie avoir lu le bail et j’accepte de le signer électroniquement. La date de signature est enregistrée.',
  );
}

Future<void> _prove(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 1));
  expect(find.text('Confirmez votre identité'), findsOneWidget);
  await tester.tap(find.text('Mot de passe'));
  await tester.pump();
  await typeInto(tester, find.byType(TextFormField).last, accountPassword);
  await tester.tap(find.text('Confirmer'));
  await settle(tester);
}

void main() {
  testWidgets('affiche le bail, ses faits, le PDF et le cadre vide', (
    tester,
  ) async {
    final backend = SignatureBackend();
    final pdf = FakePdf();
    await openSignature(tester, backend, pdf: pdf);
    expect(find.text('Signer le document'), findsWidgets);
    for (final text in [
      'Logement vide (loi du 6 juillet 1989)',
      '12 rue du Port, 13002 Marseille',
      'À signer',
      'Bailleur',
      'Agence du Port',
      'Locataire',
      'Awa Diallo',
      'Début du bail',
      'Durée',
      '36 mois',
      'Loyer hors charges',
      'bail-BL-2026-25042.pdf',
      'Votre signature',
      'Effacer',
      'Touchez ici pour signer',
      'Signer plus tard',
      'Refuser de signer',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    expect(find.text('Dépôt de garantie'), findsNothing);
    expect(find.textContaining('2 pages · '), findsOneWidget);
    expect(find.textContaining('envoyé par Agence du Port'), findsOneWidget);
    expect(
      find.textContaining('Signature sécurisée eGuardImmo'),
      findsOneWidget,
    );
    expect(pdf.opened, 1);
    expect(
      backend.calls(
        'DOWNLOAD',
        '${SignatureBackend.base}/$signatureId/document',
      ),
      hasLength(1),
    );
    expect(
      backend.calls('POST', '${SignatureBackend.base}/$signatureId/signature'),
      isEmpty,
    );
  });

  testWidgets('sans identifiant, charge le plus ancien document en attente', (
    tester,
  ) async {
    final backend = SignatureBackend();
    await openSignature(tester, backend, id: null);
    expect(backend.calls('GET', SignatureBackend.base), hasLength(1));
    expect(
      backend.calls('GET', '${SignatureBackend.base}/$signatureId'),
      hasLength(1),
    );
    expect(find.text('Touchez ici pour signer'), findsOneWidget);
  });

  testWidgets('aucun document en attente : état vide honnête', (tester) async {
    final backend = SignatureBackend(list: 'lease_signature/list_signed');
    await openSignature(tester, backend, id: null);
    expect(find.text('Aucun document à signer'), findsOneWidget);
    expect(find.text('Refuser de signer'), findsNothing);
  });

  testWidgets('signer sans cadre ni case : erreurs, aucune écriture', (
    tester,
  ) async {
    final backend = SignatureBackend();
    await openSignature(tester, backend);
    await _tapSign(tester);
    expect(find.text('Apposez votre signature dans le cadre.'), findsOneWidget);
    await _tap(tester, 'Touchez ici pour signer');
    await _tapSign(tester);
    expect(
      find.text('Cochez la case pour confirmer votre accord.'),
      findsOneWidget,
    );
    expect(backend.proven, isFalse);
    expect(
      backend.calls('POST', '${SignatureBackend.base}/$signatureId/signature'),
      isEmpty,
    );
    expect(backend.calls('POST', '/auth/reauthentication'), isEmpty);
  });

  testWidgets('effacer vide le cadre de signature', (tester) async {
    await openSignature(tester, SignatureBackend());
    await _tap(tester, 'Touchez ici pour signer');
    expect(find.text('Touchez ici pour signer'), findsNothing);
    expect(find.textContaining('Awa Diallo · '), findsOneWidget);
    await _tap(tester, 'Effacer');
    expect(find.text('Touchez ici pour signer'), findsOneWidget);
  });

  testWidgets('chemin nominal : preuve, signature avec empreinte, bail signé', (
    tester,
  ) async {
    final backend = SignatureBackend();
    await openSignature(tester, backend);
    await _fillAndSign(tester);
    await _tapSign(tester);
    await _prove(tester);
    expect(backend.calls('POST', '/auth/reauthentication'), hasLength(1));
    final sent = backend.calls(
      'POST',
      '${SignatureBackend.base}/$signatureId/signature',
    );
    expect(sent, hasLength(2));
    expect(sent.last.body, {
      'agree': true,
      'signature_kind': 'typed_name',
      'document_sha256': documentSha,
    });
    expect(find.text('Bail signé'), findsWidgets);
    expect(find.textContaining('par Awa Diallo'), findsOneWidget);
    expect(find.text('Voir mon exemplaire'), findsOneWidget);
    expect(find.text('Refuser de signer'), findsNothing);
  });

  testWidgets('preuve abandonnée : rien n’est signé', (tester) async {
    final backend = SignatureBackend();
    await openSignature(tester, backend);
    await _fillAndSign(tester);
    await _tapSign(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Confirmez votre identité'), findsOneWidget);
    await tester.tapAt(const Offset(195, 30));
    await settle(tester);
    expect(find.text('Confirmez votre identité'), findsNothing);
    expect(backend.proven, isFalse);
    expect(
      backend.calls('POST', '${SignatureBackend.base}/$signatureId/signature'),
      hasLength(1),
    );
    expect(find.text('Bail signé'), findsNothing);
    expect(find.text('Bail signé'), findsNothing);
    expect(find.text('Signer le document'), findsWidgets);
  });

  testWidgets('409 à la signature : message serveur puis document rechargé', (
    tester,
  ) async {
    final backend = SignatureBackend(
      signFailure: apiProblem('lease_signature/problem_closed', status: 409),
    );
    await openSignature(tester, backend);
    await _fillAndSign(tester);
    await _tapSign(tester);
    await _prove(tester);
    expect(
      find.textContaining('Ce document n\'est plus à signer'),
      findsOneWidget,
    );
    expect(
      backend.calls('GET', '${SignatureBackend.base}/$signatureId'),
      hasLength(2),
    );
  });

  testWidgets(
    'PDF non chargé : la signature n’est pas proposée, aucune écriture',
    (tester) async {
      final backend = SignatureBackend(documentFailure: networkFailure());
      await openSignature(tester, backend);
      await _fillAndSign(tester);
      await tester.tap(
        find.text('Signer le document').last,
        warnIfMissed: false,
      );
      await settle(tester);
      expect(
        backend.calls(
          'POST',
          '${SignatureBackend.base}/$signatureId/signature',
        ),
        isEmpty,
      );
      expect(find.text('Confirmez votre identité'), findsNothing);
    },
  );

  testWidgets(
    '409 « document non consulté » : message honnête, sans recharger',
    (tester) async {
      final backend = SignatureBackend(
        signFailure: apiProblem(
          'lease_signature/problem_not_viewed',
          status: 409,
        ),
      );
      await openSignature(tester, backend);
      await _fillAndSign(tester);
      await _tapSign(tester);
      await _prove(tester);
      expect(
        find.textContaining('Ouvrez et lisez le document avant de le signer'),
        findsOneWidget,
      );
      expect(
        backend.calls('GET', '${SignatureBackend.base}/$signatureId'),
        hasLength(1),
      );
      expect(find.text('Bail signé'), findsNothing);
    },
  );

  testWidgets('refus : motif obligatoire, puis refus enregistré', (
    tester,
  ) async {
    final backend = SignatureBackend();
    await openSignature(tester, backend);
    await _tap(tester, 'Refuser de signer');
    expect(
      find.text(
        'L’agence sera informée de votre refus. Le bail reste en brouillon.',
      ),
      findsOneWidget,
    );
    await _tap(tester, 'Confirmer le refus');
    expect(find.text('Choisissez un motif.'), findsOneWidget);
    expect(
      backend.calls('POST', '${SignatureBackend.base}/$signatureId/refusal'),
      isEmpty,
    );
    await _tap(tester, 'Loyer ou charges différents');
    await typeInto(
      tester,
      find.byType(TextField).last,
      'Le loyer ne correspond pas à l’annonce',
    );
    await _tap(tester, 'Confirmer le refus');
    final sent = backend.calls(
      'POST',
      '${SignatureBackend.base}/$signatureId/refusal',
    );
    expect(sent.single.body, {
      'reason': 'rent_or_charges',
      'note': 'Le loyer ne correspond pas à l’annonce',
    });
    expect(backend.calls('POST', '/auth/reauthentication'), isEmpty);
    expect(find.text('Signature refusée'), findsWidgets);
    expect(
      find.text(
        'Agence du Port a été informée. Motif : loyer ou charges différents.',
      ),
      findsOneWidget,
    );
    expect(find.text('Fermer'), findsOneWidget);
  });

  testWidgets(
    'refus en panne réseau : la feuille reste ouverte avec le message',
    (tester) async {
      final backend = SignatureBackend(refuseFailure: networkFailure());
      await openSignature(tester, backend);
      await _tap(tester, 'Refuser de signer');
      await _tap(tester, 'Autre motif');
      await _tap(tester, 'Confirmer le refus');
      expect(
        find.text('Connexion impossible. Vérifiez votre réseau et réessayez.'),
        findsOneWidget,
      );
      expect(find.text('Confirmer le refus'), findsOneWidget);
      expect(find.text('Signature refusée'), findsNothing);
    },
  );

  testWidgets('document déjà signé : exemplaire à relire, aucune action', (
    tester,
  ) async {
    final backend = SignatureBackend(detail: 'lease_signature/signed');
    await openSignature(tester, backend);
    expect(find.text('Bail signé'), findsOneWidget);
    expect(find.text('Voir mon exemplaire'), findsOneWidget);
    expect(find.text('Signer le document'), findsOneWidget);
    expect(find.text('Refuser de signer'), findsNothing);
    expect(find.text('Touchez ici pour signer'), findsNothing);
  });

  testWidgets('document expiré : message clair, aucune signature possible', (
    tester,
  ) async {
    final backend = SignatureBackend(detail: 'lease_signature/show_expired');
    await openSignature(tester, backend);
    expect(find.text('Document expiré'), findsOneWidget);
    expect(find.textContaining('Demandez à Agence du Port'), findsOneWidget);
    expect(find.text('Refuser de signer'), findsNothing);
  });

  testWidgets('erreur réseau au chargement : message et réessai', (
    tester,
  ) async {
    final backend = SignatureBackend(detailFailure: networkFailure());
    await openSignature(tester, backend);
    expect(
      find.text('Connexion impossible. Vérifiez votre réseau et réessayez.'),
      findsOneWidget,
    );
    expect(find.text('Réessayer'), findsOneWidget);
  });

  testWidgets('document introuvable (404) : message serveur', (tester) async {
    final backend = SignatureBackend(
      detailFailure: apiProblem(
        'lease_signature/problem_not_found',
        status: 404,
      ),
    );
    await openSignature(tester, backend);
    expect(find.text('Réessayer'), findsOneWidget);
    expect(find.text('Touchez ici pour signer'), findsNothing);
  });

  testWidgets(
    'PDF illisible : erreur et réessai, signature toujours possible',
    (tester) async {
      final backend = SignatureBackend(documentFailure: networkFailure());
      await openSignature(tester, backend);
      expect(
        find.text(
          'Le document n’a pas pu être chargé. Vérifiez votre connexion et réessayez.',
        ),
        findsOneWidget,
      );
      expect(find.text('Réessayer'), findsOneWidget);
      expect(find.text('Touchez ici pour signer'), findsOneWidget);
    },
  );

  testWidgets('le bouton Agrandir change la hauteur du cadre PDF', (
    tester,
  ) async {
    await openSignature(tester, SignatureBackend());
    final frame = find.byWidgetPredicate(
      (w) => w is SizedBox && (w.height == 320 || w.height == 500),
    );
    expect(tester.widget<SizedBox>(frame.first).height, 320);
    await tester.tap(find.byTooltip('Agrandir'));
    await settle(tester);
    expect(tester.widget<SizedBox>(frame.first).height, 500);
    await tester.tap(find.byTooltip('Ajuster à la page'));
    await settle(tester);
    expect(tester.widget<SizedBox>(frame.first).height, 320);
  });

  for (final (size, scale) in [
    (const Size(375, 812), 1.0),
    (const Size(320, 640), 1.0),
    (const Size(390, 844), 2.0),
  ]) {
    testWidgets('mise en page sans débordement ($size, texte ×$scale)', (
      tester,
    ) async {
      await openSignature(
        tester,
        SignatureBackend(),
        size: size,
        textScale: scale,
      );
      await _tap(tester, 'Touchez ici pour signer');
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Signer plus tard'), findsOneWidget);
    });
  }
}
