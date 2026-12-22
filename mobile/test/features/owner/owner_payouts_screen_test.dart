import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/services/attachment_picker.dart';
import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:eguardimmo/features/owner/viewmodels/payouts_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';
import 'owner_finance_api.dart';

const _iban = 'FR7630006000011234567890189';

String _xof(int minor) => Formatters.money(minor, currency: 'XOF');

final PickedAttachment _rib = (
  bytes: Uint8List.fromList(utf8.encode('%PDF-1.7 rib')),
  name: 'rib.pdf',
  mimeType: 'application/pdf',
);

Future<Harness> _open(
  WidgetTester tester, {
  FakeHandler handler = ownerFinanceApi,
  Size size = const Size(390, 2400),
  double textScale = 1,
  AttachmentPicker? picker,
}) => openOwner(
  tester,
  RouteName.ownerPayouts,
  handler: handler,
  size: size,
  textScale: textScale,
  attachmentPicker: picker,
);

FakeHandler _withAccount(String fixture) =>
    (call) => call.method == 'GET' && call.path == '/owner/payout-account'
    ? apiFixture(fixture)
    : ownerFinanceApi(call);

Finder _option(String label) => find.descendant(
  of: find.byType(PopupMenuItem<PayoutFilter>),
  matching: find.text(label),
);

Future<void> _openAccount(WidgetTester tester) =>
    tapText(tester, 'Compte de versement •••• 4321');

Map<String, Object?> _fields(RecordedCall call) => {
  for (final field in (call.body! as FormData).fields) field.key: field.value,
};

void main() {
  group('203 · virements', () {
    testWidgets('prochain virement, compte, totaux et liste du serveur', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text('Virements'), findsWidgets);
      expect(find.text('Prochain virement'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('déc.'), findsOneWidget);
      expect(find.text(_xof(641200)), findsWidgets);
      expect(find.text('Honoraires prélevés : ${_xof(58800)}'), findsOneWidget);
      expect(
        find.text(
          'Le jour de reversement de votre mandat n\'est pas encore arrivé.',
        ),
        findsOneWidget,
      );
      expect(find.text('Compte de versement •••• 4321'), findsOneWidget);
      expect(find.text('Actif depuis le 16 novembre 2026'), findsOneWidget);
      expect(find.text('Total versé'), findsOneWidget);
      expect(find.text(_xof(600000)), findsWidgets);
      expect(find.text('# RV-2026-0007'), findsOneWidget);
      expect(find.text('En cours'), findsOneWidget);
      expect(find.text('Prévu le 5 déc. 2026'), findsOneWidget);
      expect(find.text('Versé le 5 oct. 2026'), findsOneWidget);
      expect(find.text('Exécuté le 5 sept. 2026'), findsOneWidget);
      expect(find.text('Compte •••• 1234 · Agence du Lac'), findsNWidgets(2));
      expect(
        find.textContaining('Retourné par la banque : le montant est revenu'),
        findsOneWidget,
      );
      expect(find.text('Décembre 2026'), findsOneWidget);
    });

    testWidgets('aucun virement : état vide', (tester) async {
      await _open(
        tester,
        handler: (call) => call.method == 'GET' && call.path == '/owner/payouts'
            ? {
                'data': <Object?>[],
                'meta': {'next_cursor': null},
                'upcoming': <Object?>[],
              }
            : ownerFinanceApi(call),
      );
      expect(find.text('Aucun virement'), findsOneWidget);
      expect(
        find.text('L’agence n’a pas encore émis de virement.'),
        findsOneWidget,
      );
      expect(find.text('Total versé'), findsNothing);
    });

    testWidgets('échec du chargement : message puis « Réessayer »', (
      tester,
    ) async {
      var fail = true;
      await _open(
        tester,
        handler: failing(
          ownerFinanceApi,
          (call) => call.path == '/owner/payouts',
          failure: () => fail,
        ),
      );
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      fail = false;
      await tapText(tester, 'Réessayer');
      expect(find.text('# RV-2026-0007'), findsOneWidget);
    });

    testWidgets('filtre par statut : compteurs puis seuls les virements', (
      tester,
    ) async {
      await _open(tester);
      await tester.tap(find.byTooltip('Filtrer par statut'));
      await tester.pumpAndSettle();
      for (final label in ['Tous', 'En cours', 'Versés', 'Retournés']) {
        expect(_option(label), findsOneWidget);
      }
      await tester.tap(_option('Retournés'));
      await tester.pumpAndSettle();
      expect(find.text('# RV-2026-0005'), findsOneWidget);
      expect(find.text('# RV-2026-0006'), findsNothing);
      await tester.tap(find.byTooltip('Filtrer par statut'));
      await tester.pumpAndSettle();
      await tester.tap(_option('En cours'));
      await tester.pumpAndSettle();
      expect(find.text('# RV-2026-0007'), findsOneWidget);
      expect(find.text('# RV-2026-0005'), findsNothing);
    });

    testWidgets('ouvrir un virement va à sa fiche', (tester) async {
      final app = await _open(tester);
      await tapTooltip(tester, 'Voir le virement RV-2026-0006');
      expect(
        app.router.current,
        const AppLocation(RouteName.ownerPayout, ResourceArgs(payoutPaid)),
      );
    });

    testWidgets('compte de versement : fiche de l’état actuel', (tester) async {
      await _open(tester);
      await _openAccount(tester);
      expect(find.text('Compte actuel'), findsOneWidget);
      expect(find.text('•••• 4321'), findsOneWidget);
      expect(find.text('Délai de sécurité'), findsOneWidget);
      expect(find.text('Jusqu’au 18 novembre 2026'), findsOneWidget);
      expect(find.text('Demander un changement'), findsOneWidget);
      await tester.tap(find.text('Fermer'));
      await tester.pumpAndSettle();
      expect(find.text('Compte actuel'), findsNothing);
    });

    testWidgets('changement de compte : formulaire incomplet refusé', (
      tester,
    ) async {
      final app = await _open(tester);
      await _openAccount(tester);
      await tester.tap(find.text('Demander un changement'));
      await tester.pumpAndSettle();
      expect(find.text('FR76 …'), findsOneWidget);
      expect(find.text('Nom et prénom'), findsOneWidget);
      await tapText(tester, 'Envoyer le code par e-mail');
      expect(
        find.text(
          'Renseignez un IBAN valide, le titulaire et le justificatif.',
        ),
        findsOneWidget,
      );
      expect(app.api.calls.where((c) => c.path.contains('/requests')), isEmpty);
    });

    testWidgets('changement de compte : demande, code, confirmation', (
      tester,
    ) async {
      final app = await _open(tester, picker: FakeAttachmentPicker([_rib]));
      await _openAccount(tester);
      await tester.tap(find.text('Demander un changement'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).at(0),
        'fr76 3000 6000 0112 3456 7890 189',
      );
      await tester.enterText(find.byType(TextField).at(2), 'Famille Dossou');
      await tapText(tester, 'Ajouter le RIB');
      expect(find.text('rib.pdf'), findsOneWidget);
      await tapText(tester, 'Envoyer le code par e-mail');

      final request = app.api.calls.singleWhere(
        (c) => c.method == 'POST' && c.path == '/owner/payout-account/requests',
      );
      final fields = _fields(request);
      expect(fields['iban'], _iban);
      expect(fields['holder_name'], 'Famille Dossou');
      expect(fields['access_id'], '0193a5e1-0000-7000-8000-0000000000a1');
      expect(request.headers?['Idempotency-Key'], isNotEmpty);
      expect(find.text('Code envoyé par e-mail'), findsOneWidget);
      expect(
        find.textContaining('Un code à 6 chiffres a été envoyé'),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField).last, '12');
      await tapText(tester, 'Confirmer');
      expect(find.text('Saisissez le code à 6 chiffres.'), findsOneWidget);

      await tester.enterText(find.byType(TextField).last, '123456');
      await tapText(tester, 'Confirmer');
      final confirm = app.api.calls.singleWhere(
        (c) => c.method == 'POST' && c.path.endsWith('/confirm'),
      );
      expect(
        confirm.path,
        '/owner/payout-account/requests/$payoutRequestId/confirm',
      );
      expect(confirm.body, {'code': '123456'});
      expect(confirm.headers?['Idempotency-Key'], isNotEmpty);
      expect(find.text('Demande transmise à l’agence'), findsOneWidget);
      expect(find.text('Compte actuel'), findsNothing);
    });

    testWidgets('changement de compte : refus du serveur affiché', (
      tester,
    ) async {
      await _open(
        tester,
        picker: FakeAttachmentPicker([_rib]),
        handler: (call) =>
            call.method == 'POST' &&
                call.path == '/owner/payout-account/requests'
            ? problem(422, 'invalid_iban', 'IBAN refusé par l’agence.')
            : ownerFinanceApi(call),
      );
      await _openAccount(tester);
      await tester.tap(find.text('Demander un changement'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), _iban);
      await tester.enterText(find.byType(TextField).at(2), 'Famille Dossou');
      await tapText(tester, 'Ajouter le RIB');
      await tapText(tester, 'Envoyer le code par e-mail');
      expect(find.text('IBAN refusé par l’agence.'), findsOneWidget);
      expect(find.text('Code envoyé par e-mail'), findsNothing);
    });

    testWidgets('changement de compte : preuve d’identité exigée puis rejeu', (
      tester,
    ) async {
      var proven = false;
      final app = await _open(
        tester,
        picker: FakeAttachmentPicker([_rib]),
        handler: (call) {
          if (call.method == 'POST' && call.path == '/auth/reauthentication') {
            proven = true;
            return {
              'data': {
                'method': 'password',
                'confirmed_at': '2026-11-15T12:00:00+00:00',
                'expires_at': '2026-11-15T12:10:00+00:00',
              },
            };
          }
          if (call.method == 'POST' &&
              call.path == '/owner/payout-account/requests' &&
              !proven) {
            return problem(
              403,
              'reauthentication_required',
              'Confirmez votre identité pour continuer.',
            );
          }
          return ownerFinanceApi(call);
        },
      );
      await _openAccount(tester);
      await tester.tap(find.text('Demander un changement'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), _iban);
      await tester.enterText(find.byType(TextField).at(2), 'Famille Dossou');
      await tapText(tester, 'Ajouter le RIB');
      await tester.tap(find.text('Envoyer le code par e-mail'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Confirmez votre identité'), findsOneWidget);
      await tester.tap(find.text('Mot de passe').last);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.enterText(
        find.byType(TextFormField).last,
        'mot-de-passe-test',
      );
      await tester.tap(find.text('Confirmer'));
      await tester.pumpAndSettle();
      final posts = app.api.calls.where(
        (c) => c.method == 'POST' && c.path == '/owner/payout-account/requests',
      );
      expect(posts, hasLength(2));
      expect(find.text('Code envoyé par e-mail'), findsOneWidget);
    });

    testWidgets('demande en attente de code : la feuille reprend au code', (
      tester,
    ) async {
      final app = await _open(
        tester,
        handler: _withAccount('owner/payout_account_awaiting'),
      );
      await _openAccount(tester);
      expect(find.text('Code de confirmation'), findsWidgets);
      await tapText(tester, 'Retour');
      expect(
        app.api.calls.where(
          (c) =>
              c.method == 'DELETE' &&
              c.path == '/owner/payout-account/requests/$payoutRequestId',
        ),
        hasLength(1),
      );
      expect(find.text('FR76 …'), findsOneWidget);
    });

    testWidgets('demande en attente de l’agence : aucun nouveau changement', (
      tester,
    ) async {
      await _open(
        tester,
        handler: _withAccount('owner/payout_account_pending'),
      );
      expect(
        find.text('Changement en attente de validation par l’agence'),
        findsOneWidget,
      );
      await _openAccount(tester);
      expect(find.text('Demander un changement'), findsNothing);
      expect(
        find.text('Changement en attente de validation par l’agence'),
        findsNWidgets(2),
      );
    });

    testWidgets('aucun compte pour cet accès : carte absente', (tester) async {
      await _open(
        tester,
        handler: (call) =>
            call.method == 'GET' && call.path == '/owner/payout-account'
            ? {'data': <Object?>[]}
            : ownerFinanceApi(call),
      );
      expect(find.textContaining('Compte de versement ••••'), findsNothing);
      expect(find.text('# RV-2026-0007'), findsOneWidget);
    });

    testWidgets('320 px et texte ×1,6 : aucun débordement', (tester) async {
      await _open(tester, size: const Size(320, 2400), textScale: 1.6);
      expect(find.text('# RV-2026-0007'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('320 px et texte ×1,6 : feuille du compte sans débordement', (
      tester,
    ) async {
      await _open(tester, size: const Size(320, 2400), textScale: 1.6);
      await _openAccount(tester);
      expect(find.text('Compte actuel'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
