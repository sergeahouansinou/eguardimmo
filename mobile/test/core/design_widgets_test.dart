import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/core/widgets/amount_meter.dart';
import 'package:eguardimmo/core/widgets/dashed_frame.dart';
import 'package:eguardimmo/core/widgets/skeleton.dart';
import 'package:eguardimmo/core/widgets/status_pill.dart';
import 'package:eguardimmo/core/widgets/timeline.dart';
import 'package:eguardimmo/core/widgets/upload_zone.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  double width = 375,
  bool reduceMotion = false,
}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 800),
          disableAnimations: reduceMotion,
        ),
        child: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('Skeleton', () {
    for (final kind in SkeletonKind.values) {
      testWidgets('${kind.name} : annoncé et animé', (tester) async {
        await _pump(tester, SizedBox(height: 600, child: Skeleton(kind: kind)));
        expect(find.bySemanticsLabel('Chargement en cours'), findsOneWidget);
        expect(tester.hasRunningAnimations, isTrue);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('réduction des animations : aucune animation en cours', (
      tester,
    ) async {
      await _pump(
        tester,
        const SizedBox(height: 400, child: Skeleton()),
        reduceMotion: true,
      );
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('variante nue : peint dans une petite case', (tester) async {
      await _pump(
        tester,
        const SizedBox(
          width: 22,
          height: 28,
          child: Skeleton(
            kind: SkeletonKind.document,
            bare: true,
            label: 'Préparation du PDF',
          ),
        ),
      );
      expect(find.bySemanticsLabel('Préparation du PDF'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Timeline : jalons, méta, corps et montant', (tester) async {
    await _pump(
      tester,
      const Timeline(
        entries: [
          TimelineEntry(
            title: 'Demande signalée',
            meta: '2 décembre 2026',
            icon: Icons.flag_outlined,
            tone: PillTone.info,
          ),
          TimelineEntry(
            title: 'Paiement reçu',
            trailing: '300,00 €',
            body: 'Virement de décembre',
          ),
          TimelineEntry(title: 'Visite', upcoming: true),
        ],
      ),
      width: 320,
    );
    expect(find.text('Demande signalée'), findsOneWidget);
    expect(find.text('2 décembre 2026'), findsOneWidget);
    expect(find.text('300,00 €'), findsOneWidget);
    expect(find.text('Virement de décembre'), findsOneWidget);
    expect(find.text('Visite'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AmountMeter : pourcentage annoncé, borné à 100', (tester) async {
    await _pump(
      tester,
      const AmountMeter(
        ratio: 0.4,
        doneLabel: 'Payé',
        doneValue: '300 €',
        restLabel: 'Reste',
        restValue: '450 €',
      ),
      width: 320,
    );
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel('Payé 300 €, Reste 450 €, réglé à 40 pour cent'),
      findsOneWidget,
    );

    await _pump(
      tester,
      const AmountMeter(
        ratio: 1.7,
        doneLabel: 'Payé',
        doneValue: '750 €',
        restLabel: 'Reste',
        restValue: '0 €',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('100 %'), findsOneWidget);
  });

  group('UploadZone', () {
    testWidgets('actions appelées ; formats indiqués', (tester) async {
      var camera = 0;
      await _pump(
        tester,
        UploadZone(
          title: 'Ajouter une photo',
          hint: 'JPEG, PNG ou WebP',
          actions: [
            UploadAction(
              label: 'Prendre une photo',
              icon: Icons.photo_camera_outlined,
              onPressed: () => camera++,
            ),
            UploadAction(
              label: 'Galerie',
              icon: Icons.photo_library_outlined,
              onPressed: () {},
            ),
          ],
        ),
        width: 320,
      );
      expect(find.byType(DashedFrame), findsOneWidget);
      expect(find.text('JPEG, PNG ou WebP'), findsOneWidget);
      await tester.tap(find.text('Prendre une photo'));
      expect(camera, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('envoi en cours : actions retirées, état annoncé', (
      tester,
    ) async {
      await _pump(
        tester,
        UploadZone(
          title: 'Ajouter une photo',
          hint: 'JPEG',
          busy: true,
          busyLabel: 'Envoi de la photo…',
          error: 'Échec précédent',
          actions: [
            UploadAction(
              label: 'Galerie',
              icon: Icons.photo_library_outlined,
              onPressed: () {},
            ),
          ],
        ),
      );
      expect(find.text('Galerie'), findsNothing);
      expect(find.text('Envoi de la photo…'), findsOneWidget);
      expect(find.text('Échec précédent'), findsOneWidget);
    });
  });
}
