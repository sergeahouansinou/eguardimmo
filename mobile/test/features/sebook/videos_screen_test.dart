import 'dart:async';

import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_video.dart';
import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';
import '../../helpers/video_fixtures.dart';

const _first = VideoFixtures.first;
const _second = VideoFixtures.second;
const _third = VideoFixtures.third;

List<Map<String, Object?>> _feed() => [
  VideoFixtures.video(),
  VideoFixtures.video(
    ref: _second,
    title: 'Studio rénové proche gare',
    liked: true,
    saved: true,
    mine: true,
  ),
];

Future<(Harness, FakeVideoServer, FakeVideoPlaybacks)> _open(
  WidgetTester tester, {
  List<Map<String, Object?>>? videos,
  String? next,
  List<Map<String, Object?>> secondPage = const [],
  bool signedIn = true,
  Size size = const Size(390, 844),
  double textScale = 1,
  FakeHandler? around,
  Set<String> failing = const {},
}) async {
  final server = FakeVideoServer(
    videos: videos ?? _feed(),
    nextCursor: next,
    secondPage: secondPage,
  );
  final playbacks = FakeVideoPlaybacks(failing: failing);
  final app = await pumpApp(
    tester,
    handler: (call) => around?.call(call) ?? server.call(call),
    signedIn: signedIn,
    location: RouteName.videos,
    size: size,
    textScale: textScale,
    videoPlayback: playbacks.call,
  );
  return (app, server, playbacks);
}

void _mockClipboard(WidgetTester tester, void Function(String) onCopy) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.setData') {
        onCopy((call.arguments as Map)['text'] as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

void main() {
  group('flux', () {
    testWidgets('affiche la première vidéo et la lit en silence', (
      tester,
    ) async {
      final (_, _, playbacks) = await _open(tester);

      expect(find.text('Agence Mandat Sud'), findsOneWidget);
      expect(find.text('Villa avec jardin et garage'), findsOneWidget);
      expect(find.text('Limeil-Brévannes'), findsOneWidget);
      expect(find.textContaining('1\u202f450'), findsOneWidget);
      expect(find.text('#longuedurée #maison #140m2 #4ch'), findsOneWidget);
      expect(find.text('128'), findsOneWidget);
      expect(find.text('Voir l’annonce'), findsOneWidget);
      expect(find.byTooltip('J’aime'), findsOneWidget);
      expect(find.byTooltip('Commentaires'), findsOneWidget);
      expect(find.byTooltip('Enregistrer'), findsOneWidget);
      expect(find.byTooltip('Partager'), findsOneWidget);
      expect(find.byTooltip('Plus d’options'), findsOneWidget);

      final current = playbacks.of(VideoFixtures.streamUrl(_first))!;
      expect(current.playing, isTrue);
      expect(playbacks.of(VideoFixtures.streamUrl(_second))!.playing, isFalse);
    });

    testWidgets('état vide : message explicite sur fond sombre', (
      tester,
    ) async {
      await _open(tester, videos: []);
      expect(find.text('Aucune vidéo pour le moment'), findsOneWidget);
    });

    testWidgets('échec du flux : message et nouvel essai', (tester) async {
      var broken = true;
      final server = FakeVideoServer(videos: _feed());
      final app = await pumpApp(
        tester,
        handler: (call) => call.path == '/marketplace/videos' && broken
            ? networkFailure()
            : server.call(call),
        location: RouteName.videos,
        videoPlayback: FakeVideoPlaybacks().call,
      );
      expect(find.text('Les vidéos ne sont pas disponibles'), findsOneWidget);

      broken = false;
      await _tap(tester, find.text('Réessayer'));
      expect(find.text('Agence Mandat Sud'), findsOneWidget);
      expect(
        app.api.calls.where((c) => c.path == '/marketplace/videos'),
        hasLength(2),
      );
    });

    testWidgets('lecture / pause au toucher, avec libellé accessible', (
      tester,
    ) async {
      final (_, _, playbacks) = await _open(tester);
      final playback = playbacks.of(VideoFixtures.streamUrl(_first))!;
      expect(find.bySemanticsLabel('Mettre en pause'), findsOneWidget);

      await tester.tapAt(const Offset(150, 300));
      await tester.pumpAndSettle();
      expect(playback.playing, isFalse);
      expect(find.bySemanticsLabel('Lire la vidéo'), findsOneWidget);

      await tester.tapAt(const Offset(150, 300));
      await tester.pumpAndSettle();
      expect(playback.playing, isTrue);
    });

    testWidgets('lecture impossible : message et « Réessayer »', (
      tester,
    ) async {
      await _open(tester, failing: {VideoFixtures.streamUrl(_first)});
      expect(find.text('La vidéo n’a pas pu être lue.'), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);
    });

    testWidgets('légende repliable : voir plus / voir moins', (tester) async {
      await _open(tester);
      expect(find.text('voir plus'), findsOneWidget);
      await _tap(tester, find.text('voir plus'));
      expect(find.text('voir moins'), findsOneWidget);
      await _tap(tester, find.text('voir moins'));
      expect(find.text('voir plus'), findsOneWidget);
    });

    testWidgets('légende courte : pas de lien voir plus', (tester) async {
      await _open(
        tester,
        videos: [VideoFixtures.video(caption: 'Vue dégagée.')],
      );
      expect(find.text('voir plus'), findsNothing);
    });

    testWidgets('balayage : la vidéo suivante prend la lecture', (
      tester,
    ) async {
      final (_, _, playbacks) = await _open(
        tester,
        videos: [
          VideoFixtures.video(),
          VideoFixtures.video(ref: _second, title: 'Studio rénové'),
          VideoFixtures.video(ref: _third, title: 'Loft sur cour'),
        ],
      );
      await tester.fling(find.byType(PageView), const Offset(0, -500), 2000);
      await tester.pumpAndSettle();

      expect(find.text('Studio rénové'), findsOneWidget);
      expect(playbacks.of(VideoFixtures.streamUrl(_second))!.playing, isTrue);
      expect(playbacks.of(VideoFixtures.streamUrl(_first))!.playing, isFalse);

      await tester.fling(find.byType(PageView), const Offset(0, -500), 2000);
      await tester.pumpAndSettle();
      expect(playbacks.of(VideoFixtures.streamUrl(_first)), isNull);
      expect(playbacks.alive, hasLength(2));
    });

    testWidgets('pagination : la suite est demandée avec le curseur', (
      tester,
    ) async {
      final (app, _, _) = await _open(
        tester,
        next: 'curseur-2',
        secondPage: [VideoFixtures.video(ref: _third, title: 'Loft sur cour')],
      );
      await tester.fling(find.byType(PageView), const Offset(0, -500), 2000);
      await tester.pumpAndSettle();

      final calls = app.api.calls.where((c) => c.path == '/marketplace/videos');
      expect(calls.last.query, containsPair('after', 'curseur-2'));

      await tester.fling(find.byType(PageView), const Offset(0, -500), 2000);
      await tester.pumpAndSettle();
      expect(find.text('Loft sur cour'), findsOneWidget);
    });

    testWidgets('pagination en échec : message d’avertissement', (
      tester,
    ) async {
      final server = FakeVideoServer(videos: _feed(), nextCursor: 'curseur-2');
      await _open(
        tester,
        next: 'curseur-2',
        around: (call) =>
            call.path == '/marketplace/videos' && call.query?['after'] != null
            ? networkFailure()
            : server.call(call),
      );
      await tester.fling(find.byType(PageView), const Offset(0, -500), 2000);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 3));
    });

    testWidgets('avatar d’agence : ouvre la fiche agence', (tester) async {
      final (app, _, _) = await _open(tester);
      await _tap(tester, find.byTooltip('Voir l’agence Agence Mandat Sud'));
      expect(
        app.router.current,
        const AppLocation(
          RouteName.agency,
          AgencyArgs(VideoFixtures.agencyRef),
        ),
      );
    });

    testWidgets('Voir l’annonce : ouvre l’annonce', (tester) async {
      final (app, _, _) = await _open(tester);
      await _tap(tester, find.text('Voir l’annonce'));
      expect(app.router.current.name, RouteName.listing);
      expect(app.router.current.arguments, isA<ListingArgs>());
    });
  });

  group('j’aime et enregistrer', () {
    testWidgets('j’aime est optimiste puis confirmé par le serveur', (
      tester,
    ) async {
      final gate = Completer<void>();
      final (app, server, _) = await _open(tester);
      server.gates['PUT like'] = gate;

      await tester.tap(find.byTooltip('J’aime'));
      await tester.pump();
      expect(find.text('129'), findsOneWidget);
      expect(find.text('128'), findsNothing);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('129'), findsOneWidget);
      expect(
        app.api.calls.any(
          (c) => c.method == 'PUT' && c.path.endsWith('/$_first/like'),
        ),
        isTrue,
      );
    });

    testWidgets('j’aime en échec : retour arrière et message clair', (
      tester,
    ) async {
      final (_, server, _) = await _open(tester);
      server.failures['PUT like'] = networkFailure();

      await tester.tap(find.byTooltip('J’aime'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('128'), findsOneWidget);
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 3));
    });

    testWidgets('retirer un j’aime déjà donné', (tester) async {
      final (app, _, _) = await _open(tester);
      await tester.fling(find.byType(PageView), const Offset(0, -500), 2000);
      await tester.pumpAndSettle();

      await _tap(tester, find.byTooltip('J’aime'));
      expect(
        app.api.calls.any(
          (c) => c.method == 'DELETE' && c.path.endsWith('/$_second/like'),
        ),
        isTrue,
      );
    });

    testWidgets('enregistrer est optimiste, puis annulé en cas d’échec', (
      tester,
    ) async {
      final (_, server, _) = await _open(tester);
      final gate = Completer<void>();
      server.gates['PUT save'] = gate;
      server.failures['PUT save'] = networkFailure();

      await tester.tap(find.byTooltip('Enregistrer'));
      await tester.pump();
      expect(find.text('15'), findsOneWidget);
      gate.complete();
      await tester.pumpAndSettle(const Duration(seconds: 3));
      expect(find.text('14'), findsOneWidget);
      expect(find.text('15'), findsNothing);
    });

    testWidgets('déconnecté : j’aime ouvre la connexion, rien n’est envoyé', (
      tester,
    ) async {
      final (app, _, _) = await _open(tester, signedIn: false);
      await _tap(tester, find.byTooltip('J’aime'));

      expect(app.router.current, const AppLocation(RouteName.login));
      expect(app.api.calls.where((c) => c.method == 'PUT'), isEmpty);
    });

    testWidgets('le flux se lit sans compte', (tester) async {
      await _open(tester, signedIn: false);
      expect(find.text('Villa avec jardin et garage'), findsOneWidget);
    });
  });

  group('commentaires', () {
    Map<String, Object?> mine() => VideoFixtures.comment(
      id: '0193a5e3-0000-7000-8000-0000000000c2',
      name: 'Koffi A.',
      initials: 'KA',
      text: 'Merci pour la visite.',
      mine: true,
    );

    testWidgets('ouverture : titre avec le total, liste, lecture en pause', (
      tester,
    ) async {
      final (_, server, playbacks) = await _open(tester);
      server.comments[_first] = [VideoFixtures.comment(), mine()];

      await _tap(tester, find.byTooltip('Commentaires'));
      expect(find.text('2 commentaires'), findsOneWidget);
      expect(find.textContaining('Ariane E.'), findsOneWidget);
      expect(find.text('Le jardin est-il clôturé ?'), findsOneWidget);
      expect(find.text('AE'), findsOneWidget);
      expect(find.text('Ajouter un commentaire…'), findsOneWidget);
      expect(find.text('Supprimer'), findsOneWidget);
      expect(playbacks.of(VideoFixtures.streamUrl(_first))!.playing, isFalse);

      await _tap(tester, find.byTooltip('Fermer'));
      expect(playbacks.of(VideoFixtures.streamUrl(_first))!.playing, isTrue);
    });

    testWidgets('aucun commentaire : message d’état', (tester) async {
      await _open(tester);
      await _tap(tester, find.byTooltip('Commentaires'));
      expect(find.text('Aucun commentaire pour le moment'), findsOneWidget);
    });

    testWidgets('envoyer : désactivé si vide, puis publié et compté', (
      tester,
    ) async {
      final (app, server, _) = await _open(tester);
      await _tap(tester, find.byTooltip('Commentaires'));

      final send = find.bySemanticsLabel('Envoyer');
      expect(
        tester.getSemantics(send).flagsCollection.isEnabled.name,
        'isFalse',
      );

      await tester.enterText(
        find.byType(TextField),
        '  Visite possible samedi ? ',
      );
      await tester.pump();
      await _tap(tester, send);

      final posted = server.posted.singleWhere(
        (c) => c.path.endsWith('/comments'),
      );
      expect(posted.body, {'text': 'Visite possible samedi ?'});
      expect(find.text('Visite possible samedi ?'), findsOneWidget);
      expect(find.textContaining('Koffi A.'), findsOneWidget);
      expect(find.text('1 commentaire'), findsOneWidget);
      expect(app.api.calls.where((c) => c.method == 'POST'), isNotEmpty);
    });

    testWidgets('répondre : bandeau annulable, parent_id transmis', (
      tester,
    ) async {
      final (_, server, _) = await _open(tester);
      final parent = VideoFixtures.comment();
      server.comments[_first] = [parent];
      await _tap(tester, find.byTooltip('Commentaires'));

      await _tap(tester, find.text('Répondre'));
      expect(find.text('Réponse à Ariane E.'), findsOneWidget);
      await _tap(tester, find.byTooltip('Annuler la réponse'));
      expect(find.text('Réponse à Ariane E.'), findsNothing);

      await _tap(tester, find.text('Répondre'));
      await tester.enterText(find.byType(TextField), 'Oui, côté rue.');
      await tester.pump();
      await _tap(tester, find.bySemanticsLabel('Envoyer'));

      final body = server.posted.last.body! as Map<String, Object?>;
      expect(body['parent_id'], parent['id']);
      expect(body['text'], '@Ariane E. Oui, côté rue.');
    });

    testWidgets('supprimer son commentaire, jamais celui d’autrui', (
      tester,
    ) async {
      final (app, server, _) = await _open(tester);
      server.comments[_first] = [VideoFixtures.comment(), mine()];
      await _tap(tester, find.byTooltip('Commentaires'));
      expect(find.text('Supprimer'), findsOneWidget);

      await _tap(tester, find.text('Supprimer'));
      expect(find.text('Merci pour la visite.'), findsNothing);
      expect(find.text('Le jardin est-il clôturé ?'), findsOneWidget);
      expect(
        app.api.calls.any(
          (c) =>
              c.method == 'DELETE' &&
              c.path.endsWith('/comments/0193a5e3-0000-7000-8000-0000000000c2'),
        ),
        isTrue,
      );
    });

    testWidgets('échec de suppression : le commentaire revient', (
      tester,
    ) async {
      final (_, server, _) = await _open(tester);
      server.comments[_first] = [mine()];
      server.failures['DELETE comments'] = networkFailure();
      await _tap(tester, find.byTooltip('Commentaires'));

      await tester.tap(find.text('Supprimer'));
      await tester.pumpAndSettle();
      expect(find.text('Merci pour la visite.'), findsOneWidget);
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
    });

    testWidgets('chargement en échec : message et « Réessayer »', (
      tester,
    ) async {
      final (_, server, _) = await _open(tester);
      server.failures['GET comments'] = networkFailure();
      await _tap(tester, find.byTooltip('Commentaires'));

      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      server.failures.clear();
      await _tap(tester, find.text('Réessayer'));
      expect(find.text('Aucun commentaire pour le moment'), findsOneWidget);
    });

    testWidgets('déconnecté : l’envoi demande de se connecter', (tester) async {
      final (app, _, _) = await _open(tester, signedIn: false);
      await _tap(tester, find.byTooltip('Commentaires'));
      await tester.enterText(find.byType(TextField), 'Bonjour');
      await tester.pump();
      await _tap(tester, find.bySemanticsLabel('Envoyer'));

      expect(app.router.current, const AppLocation(RouteName.login));
      expect(app.api.calls.where((c) => c.method == 'POST'), isEmpty);
    });
  });

  group('options, signalement, suppression, partage', () {
    testWidgets('signaler : motifs, envoi puis confirmation', (tester) async {
      final (_, server, _) = await _open(tester);
      await _tap(tester, find.byTooltip('Plus d’options'));
      expect(find.text('Signaler'), findsOneWidget);
      expect(find.text('Supprimer'), findsNothing);
      expect(find.text('Fermer'), findsOneWidget);

      await _tap(tester, find.text('Signaler'));
      for (final label in [
        'Contenu inapproprié',
        'Spam',
        'Atteinte aux droits d’auteur',
        'Violence',
        'Autre',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      await tester.tap(find.text('Spam'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(server.posted.last.body, {'reason': 'spam'});
      expect(find.text('Signalement envoyé'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 3));
    });

    testWidgets('déjà signalée : message clair', (tester) async {
      final (_, server, _) = await _open(tester);
      server.failures['POST reports'] = problem(
        409,
        'video_report_already_submitted',
        'Déjà signalée.',
      );
      await _tap(tester, find.byTooltip('Plus d’options'));
      await _tap(tester, find.text('Signaler'));
      await tester.tap(find.text('Violence'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Vous avez déjà signalé cette vidéo.'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 3));
    });

    testWidgets('supprimer : seulement sur sa vidéo, avec confirmation', (
      tester,
    ) async {
      final (app, server, _) = await _open(tester);
      await tester.fling(find.byType(PageView), const Offset(0, -500), 2000);
      await tester.pumpAndSettle();

      await _tap(tester, find.byTooltip('Plus d’options'));
      await _tap(tester, find.text('Supprimer'));
      expect(find.text('Supprimer la vidéo ?'), findsOneWidget);
      expect(find.text('Cette action est irréversible.'), findsOneWidget);

      await _tap(tester, find.text('Annuler'));
      expect(app.api.calls.where((c) => c.method == 'DELETE'), isEmpty);
      expect(find.text('Supprimer la vidéo ?'), findsNothing);

      await _tap(tester, find.byTooltip('Plus d’options'));
      await _tap(tester, find.text('Supprimer'));
      await tester.tap(find.text('Supprimer').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(
        app.api.calls.any(
          (c) => c.method == 'DELETE' && c.path.endsWith('/$_second'),
        ),
        isTrue,
      );
      expect(server.videos.where((v) => v['ref'] == _second), isEmpty);
      expect(find.text('Vidéo supprimée'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 3));
    });

    testWidgets('partager : copie le lien rendu par le serveur', (
      tester,
    ) async {
      String? copied;
      _mockClipboard(tester, (text) => copied = text);
      final (_, _, _) = await _open(tester);

      await tester.tap(find.byTooltip('Partager'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(copied, 'https://sebook.test/videos/$_first');
      expect(find.text('Lien de la vidéo copié'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 3));
    });

    testWidgets('partager en échec : rien n’est copié, message clair', (
      tester,
    ) async {
      String? copied;
      _mockClipboard(tester, (text) => copied = text);
      final (_, server, _) = await _open(tester);
      server.failures['POST share'] = networkFailure();

      await tester.tap(find.byTooltip('Partager'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(copied, isNull);
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 3));
    });
  });

  group('adaptation', () {
    for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
      testWidgets('aucun débordement à $width px, texte ×$scale', (
        tester,
      ) async {
        await _open(tester, size: Size(width, 700), textScale: scale);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byTooltip('Commentaires'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.byTooltip('Fermer'));
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Plus d’options'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
