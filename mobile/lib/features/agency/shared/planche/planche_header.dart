import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/widgets/header_back.dart';
import 'planche_icons.dart';
import 'planche_page.dart';
import 'planche_style.dart';

/// Bouton icône nu de l'en-tête (`.ib`) : 40 px, info-bulle et sémantique.
/// [accent] donne la teinte bleue et l'icône de 24 px de `.ib.add`.
class const PlancheHeaderAction({
  super.key,
  required final IconData icon,
  required final String tooltip,
  required final VoidCallback? onPressed,
  final bool accent = false,
  final bool highlighted = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        excludeSemantics: true,
        child: InkResponse(
          onTap: onPressed,
          radius: 22,
          child: SizedBox.square(
            dimension: 40,
            child: Icon(
              icon,
              size: accent ? 24 : 20,
              color: accent || highlighted
                  ? PlancheColors.accent
                  : PlancheColors.text2,
            ),
          ),
        ),
      ),
    );
  }
}

/// En-tête des listes principales : anneau de progression et initiales, nom
/// de l'agence, actions nues puis cloche. Le toucher sur l'identité ouvre le
/// menu du compte ([onOpenMenu]). La cloche ([bell], voir `PlancheBell`) est
/// passée par l'écran pour que le kit ne dépende pas du routeur.
class const PlancheListHeader({
  super.key,
  required final String name,
  required final String subtitle,
  required final String initials,
  final double progress = 0,
  final VoidCallback? onOpenMenu,
  final List<Widget> actions = const [],
  final Widget? bell,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final pushed = isPushedPage(context);
    final identity = Row(
      spacing: 10,
      children: [
        _Ring(progress: progress, initials: initials),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  height: 20 / 15,
                  fontWeight: FontWeight.w600,
                  color: PlancheColors.text,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: PlancheText.t2,
              ),
            ],
          ),
        ),
      ],
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(
        PlanchePageScope.sideOf(context, PlancheLayout.gutter),
        4,
        PlanchePageScope.sideOf(context, 10),
        4,
      ),
      child: Row(
        spacing: 2,
        children: [
          if (pushed)
            const Expanded(child: HeaderBack())
          else
            Expanded(
              child: Semantics(
                button: true,
                label: 'Compte et menu de $name',
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: onOpenMenu,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: identity,
                  ),
                ),
              ),
            ),
          ...actions,
          ?bell,
        ],
      ),
    );
  }
}

class const _Ring({
  required final double progress,
  required final String initials,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: 44,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: const Size.square(44),
              painter: _RingPainter(progress.clamp(0, 1)),
            ),
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: PlancheColors.accentTint,
                shape: BoxShape.circle,
              ),
              child: Text(
                initials,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: PlancheColors.accentDark,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const _RingPainter(final double progress) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: 20);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = PlancheColors.surface;
    canvas.drawCircle(rect.center, 20, track);
    if (progress <= 0) return;
    final fill = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..color = PlancheColors.accent;
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progress, false, fill);
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// En-tête des écrans de détail et de saisie (`.sh-top.det`) : retour bleu,
/// titre centré, actions à droite, filet fin dessous.
class const PlancheDetailHeader({
  super.key,
  required final String title,
  final VoidCallback? onBack,
  final List<Widget> actions = const [],
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: PlancheColors.background,
        border: Border(
          bottom: BorderSide(
            width: .5,
            color: EgBrightness.pick(
              const Color(0x2414202A),
              const Color(0x24FFFFFF),
            ),
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
        child: Row(
          children: [
            Tooltip(
              message: 'Retour',
              child: Semantics(
                button: true,
                label: 'Retour',
                excludeSemantics: true,
                child: InkResponse(
                  onTap:
                      onBack ??
                      () => Navigator.maybeOf(context)?.maybePop<Object?>(),
                  radius: 24,
                  child: SizedBox.square(
                    dimension: 44,
                    child: Icon(
                      PlancheIcons.back,
                      size: 22,
                      color: PlancheColors.accent,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: PlancheText.detailTitle,
                ),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 44),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.end,
                children: actions,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum PlancheTitleSize() {
  normal,
  large,
  extraLarge;

  TextStyle get style => switch (this) {
    normal => PlancheText.title,
    large => PlancheText.titleLg,
    extraLarge => PlancheText.titleXl,
  };
}

/// Gros titre de liste (`.sh-big`) et, à droite, un contrôle comme le select
/// de statut. La taille se réduit pour les intitulés longs.
class const PlancheBigTitle({
  super.key,
  required final String title,
  final Widget? trailing,
  final PlancheTitleSize size = PlancheTitleSize.normal,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        PlanchePageScope.sideOf(context, PlancheLayout.gutter),
        2,
        PlanchePageScope.sideOf(context, PlancheLayout.gutter),
        6,
      ),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: size.style,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
