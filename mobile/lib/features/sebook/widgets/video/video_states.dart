import 'package:flutter/material.dart';

import '../home/listing_placeholder.dart';
import 'video_pulse.dart';
import 'video_style.dart';

/// Aucune vidéo publiée : message centré sur fond sombre. Tirer vers le bas
/// relit le flux.
class const VideoEmpty({
  super.key,
  required final Future<void> Function() onRefresh,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: box.maxHeight,
            child: const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 32, vertical: 40),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    ExcludeSemantics(
                      child: Icon(
                        VideoIcons.empty,
                        size: 48,
                        color: VideoColors.white60,
                      ),
                    ),
                    _Title('Aucune vidéo pour le moment'),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const VideoFailure({
  super.key,
  required final String message,
  required final VoidCallback onRetry,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            const ExcludeSemantics(
              child: Icon(
                VideoIcons.empty,
                size: 48,
                color: VideoColors.white60,
              ),
            ),
            const _Title('Les vidéos ne sont pas disponibles'),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                height: 18 / 13,
                color: VideoColors.white70,
              ),
            ),
            VideoTextButton(label: 'Réessayer', onTap: onRetry),
          ],
        ),
      ),
    );
  }
}

class const _Title(final String text) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 15,
          height: 20 / 15,
          fontWeight: FontWeight.w600,
          color: VideoColors.white,
        ),
      ),
    );
  }
}

/// Bouton texte blanc de 40 px de haut (`.btn2` de la maquette).
class const VideoTextButton({
  super.key,
  required final String label,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40, minWidth: 44),
          child: Center(
            widthFactor: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  height: 20 / 14,
                  fontWeight: FontWeight.w600,
                  color: VideoColors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Chargement du flux : la page type en silhouette, sur le même fond que les
/// vidéos.
class const VideoLoading({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final bottom =
        MediaQuery.paddingOf(context).bottom + VideoLayout.aboveTabBar;
    return Semantics(
      label: 'Chargement des vidéos',
      liveRegion: true,
      child: ExcludeSemantics(
        child: ColoredBox(
          color: VideoColors.stage,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: EdgeInsets.only(top: VideoLayout.posterTop),
                  child: Opacity(
                    opacity: .6,
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: ListingPlaceholder(),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: VideoLayout.infoLeft,
                right: VideoLayout.infoRight,
                bottom: bottom,
                child: const VideoPulse(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      VideoBone(height: 16, width: 140),
                      VideoBone(height: 14, width: 200),
                      VideoBone(height: 14, width: 120),
                      VideoBone(height: 32, width: 124, radius: 16),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: VideoLayout.actionsInset,
                bottom: bottom,
                width: VideoLayout.actionsWidth,
                child: const VideoPulse(
                  child: Column(
                    spacing: 18,
                    children: [
                      VideoBone(height: 48, width: 48, radius: 24),
                      VideoBone(height: 30, width: 30, radius: 15),
                      VideoBone(height: 30, width: 30, radius: 15),
                      VideoBone(height: 30, width: 30, radius: 15),
                      VideoBone(height: 30, width: 30, radius: 15),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
