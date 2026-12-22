import 'package:eguardimmo/features/agency/organization/agencies/models/ownership_transfer.dart';
import 'package:eguardimmo/features/agency/organization/agencies/screens/ownership_transfer_screen.dart';
import 'package:eguardimmo/features/agency/organization/agencies/viewmodels/ownership_transfer_viewmodel.dart';
import 'package:eguardimmo/features/agency/organization/agencies/widgets/transfer/transfer_agency_card.dart';
import 'package:eguardimmo/features/agency/organization/services/organization_service.dart';
import 'package:eguardimmo/features/agency/organization/viewmodels/organization_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'agencies_harness.dart';

Widget _page({PendingTransfer? pending}) => ChangeNotifierProvider(
  create: (c) =>
      OrganizationViewModel(c.read<OrganizationService>(), portId)..load(),
  child: ChangeNotifierProvider(
    create: (_) => OwnershipTransferViewModel(pending: pending),
    child: const OwnershipTransferScreen(),
  ),
);

Future<AgenciesApp> _pump(
  WidgetTester tester, {
  AgenciesBackend? backend,
  PendingTransfer? pending,
  Size size = const Size(390, 900),
  double textScale = 1,
}) => pumpAgencies(
  tester,
  page: () => _page(pending: pending),
  backend: backend,
  size: size,
  textScale: textScale,
);

final _pending = PendingTransfer(
  email: 'nouveau@exemple.fr',
  sentOn: DateTime(2026, 11, 12),
  expiresOn: DateTime(2026, 11, 19, 23, 59),
);

Future<void> _enter(WidgetTester tester, String key, String value) async {
  await tester.ensureVisible(find.byKey(ValueKey(key)));
  await tester.enterText(find.byKey(ValueKey(key)), value);
  await tester.pump();
}

Future<void> _fillValid(WidgetTester tester) async {
  await _enter(tester, 'transfer-email', 'Nouveau@Exemple.fr');
  await _enter(tester, 'transfer-name', 'agence du port');
  await _enter(tester, 'transfer-password', 'valeur de test');
}

Future<void> _send(WidgetTester tester) async {
  await tester.tap(find.text('Envoyer l’invitation'));
  await tester.pumpAndSettle();
}

void main() {
  group('Formulaire', () {
    testWidgets('contenu : agence, titulaire actuel, avertissement, champs', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.text('Transfert de propriété'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(TransferAgencyCard),
          matching: find.text('Agence du Port'),
        ),
        findsOneWidget,
      );
      expect(find.text('Propriétaire actuel : Jeanne Martin'), findsOneWidget);
      expect(find.text('jeanne@exemple.fr'), findsOneWidget);
      expect(
        find.textContaining(
          'Le nouveau propriétaire dispose de 7 jours pour accepter.',
        ),
        findsOneWidget,
      );
      expect(find.text('Futur propriétaire'), findsOneWidget);
      expect(find.text('Confirmation'), findsOneWidget);
      expect(
        find.textContaining('Saisissez le nom de l’agence : Agence du Port'),
        findsOneWidget,
      );
      expect(find.text('owner@example.com'), findsOneWidget);
      expect(find.text('Ex : départ à la retraite, cession…'), findsOneWidget);
      expect(find.text('0 / 1000'), findsOneWidget);
      expect(find.text('Envoyer l’invitation'), findsOneWidget);
      expect(find.text('En attente'), findsNothing);
    });

    testWidgets('le compteur de la raison suit la saisie', (tester) async {
      await _pump(tester);
      await _enter(tester, 'transfer-why', 'Départ à la retraite');
      expect(find.text('20 / 1000'), findsOneWidget);
    });

    testWidgets('l’œil affiche puis masque le mot de passe', (tester) async {
      await _pump(tester);
      await _enter(tester, 'transfer-password', 'secret');
      EditableText field() => tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(const ValueKey('transfer-password')),
          matching: find.byType(EditableText),
        ),
      );
      expect(field().obscureText, isTrue);
      await tester.tap(find.byTooltip('Afficher le mot de passe'));
      await tester.pump();
      expect(field().obscureText, isFalse);
      expect(find.byTooltip('Masquer le mot de passe'), findsOneWidget);
    });

    testWidgets('seul le titulaire voit le formulaire', (tester) async {
      await _pump(
        tester,
        backend: AgenciesBackend(roles: 'organization/roles_manager'),
      );
      expect(find.text(OwnershipTransferScreen.ownerOnly), findsOneWidget);
      expect(find.text('Envoyer l’invitation'), findsNothing);
      expect(find.text('Futur propriétaire'), findsNothing);
    });

    for (final (label, size, scale) in [
      ('320 px', const Size(320, 700), 1.0),
      ('200 % de texte', const Size(375, 900), 2.0),
    ]) {
      testWidgets('aucun débordement à $label', (tester) async {
        await _pump(tester, size: size, textScale: scale);
        await _send(tester);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Validations', () {
    testWidgets('champs vides : toutes les erreurs, aucune confirmation', (
      tester,
    ) async {
      final app = await _pump(tester);
      await _send(tester);
      expect(find.text('Adresse e-mail invalide.'), findsOneWidget);
      expect(
        find.text('Le nom saisi ne correspond pas à celui de l’agence.'),
        findsOneWidget,
      );
      expect(find.text('Champ requis'), findsOneWidget);
      expect(find.text('Transférer la propriété ?'), findsNothing);
      expect(app.writes(), isEmpty);
    });

    testWidgets('se transférer la propriété à soi-même est refusé', (
      tester,
    ) async {
      await _pump(tester);
      await _enter(tester, 'transfer-email', ' Jeanne@exemple.fr ');
      await _send(tester);
      expect(
        find.text(
          'Vous ne pouvez pas vous transférer la propriété à vous-même.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('le nom de l’agence s’accepte sans tenir compte de la casse', (
      tester,
    ) async {
      await _pump(tester);
      await _fillValid(tester);
      await _send(tester);
      expect(
        find.text('Le nom saisi ne correspond pas à celui de l’agence.'),
        findsNothing,
      );
      expect(find.text('Transférer la propriété ?'), findsOneWidget);
    });
  });

  group('Limite du serveur', () {
    testWidgets(
      'confirmé : message honnête, aucun appel, mot de passe effacé',
      (tester) async {
        final app = await _pump(tester);
        await _fillValid(tester);
        await _send(tester);
        expect(find.textContaining('nouveau@exemple.fr'), findsWidgets);
        await tester.tap(find.text('Envoyer l’invitation').last);
        await tester.pumpAndSettle();
        expect(find.text(OwnershipTransferLimit.send), findsWidgets);
        expect(find.text('Transfert en cours'), findsNothing);
        expect(app.writes(), isEmpty);
        expect(
          app.api.calls.where((call) => call.path.contains('transfer')),
          isEmpty,
        );
        expect(
          tester
              .widget<TextField>(
                find.descendant(
                  of: find.byKey(const ValueKey('transfer-password')),
                  matching: find.byType(TextField),
                ),
              )
              .controller!
              .text,
          isEmpty,
        );
      },
    );

    testWidgets('« Non, annuler » : aucun message, aucun appel', (
      tester,
    ) async {
      final app = await _pump(tester);
      await _fillValid(tester);
      await _send(tester);
      await tester.tap(find.text('Non, annuler'));
      await tester.pumpAndSettle();
      expect(find.text(OwnershipTransferLimit.send), findsNothing);
      expect(app.writes(), isEmpty);
    });
  });

  group('Transfert en cours', () {
    testWidgets('invitation, étapes, statut et actions', (tester) async {
      await _pump(tester, pending: _pending);
      expect(find.text('En attente'), findsOneWidget);
      expect(find.text('Transfert en cours'), findsOneWidget);
      expect(find.text('Invitation envoyée'), findsOneWidget);
      expect(find.text('12 nov. 2026'), findsOneWidget);
      expect(
        find.text('Acceptation par le nouveau propriétaire'),
        findsOneWidget,
      );
      expect(find.text('En attente, 4 jours restants'), findsOneWidget);
      expect(find.text('Vous devenez administrateur'), findsOneWidget);
      expect(find.text('Après acceptation'), findsOneWidget);
      expect(find.text('Renvoyer l’invitation'), findsOneWidget);
      expect(find.text('Annuler le transfert'), findsOneWidget);
      expect(find.text('Envoyer l’invitation'), findsNothing);
      expect(find.text('Futur propriétaire'), findsNothing);
    });

    testWidgets('renvoyer : message honnête, aucun appel', (tester) async {
      final app = await _pump(tester, pending: _pending);
      await tester.tap(find.text('Renvoyer l’invitation'));
      await tester.pumpAndSettle();
      expect(find.text(OwnershipTransferLimit.resend), findsWidgets);
      expect(app.writes(), isEmpty);
    });

    testWidgets('annuler : confirmation puis message honnête', (tester) async {
      final app = await _pump(tester, pending: _pending);
      await tester.tap(find.text('Annuler le transfert'));
      await tester.pumpAndSettle();
      expect(find.text('Annuler le transfert ?'), findsOneWidget);
      await tester.tap(find.text('Annuler le transfert').last);
      await tester.pumpAndSettle();
      expect(find.text(OwnershipTransferLimit.cancel), findsWidgets);
      expect(find.text('Transfert en cours'), findsOneWidget);
      expect(app.writes(), isEmpty);
    });

    for (final (label, size, scale) in [
      ('320 px', const Size(320, 700), 1.0),
      ('200 % de texte', const Size(375, 900), 2.0),
    ]) {
      testWidgets('aucun débordement à $label', (tester) async {
        await _pump(tester, pending: _pending, size: size, textScale: scale);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
