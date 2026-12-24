import 'package:flutter/material.dart';

import '../home/listing_placeholder.dart';
import 'video_playback.dart';
import 'video_style.dart';

/// Image de la page : la vidéo dès qu'elle est prête, sinon l'affiche, sinon
/// l'illustration de repli de l'annonce posée comme sur la maquette (carré à
/// 110 px du haut, à 60 % d'opacité).
class const VideoStage({
  super.key,
  required final String? posterUrl,
  required final VideoPlayback? playback,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final source = playback;
    if (source == null) return _Poster(url: posterUrl);
    return ListenableBuilder(
      listenable: source,
      builder: (context, _) =>
          source.ready ? _Frame(playback: source) : _Poster(url: posterUrl),
    );
  }
}

class const _Frame({required final VideoPlayback playback})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final ratio = playback.aspectRatio;
    final view = AspectRatio(aspectRatio: ratio, child: playback.buildView());
    return ColoredBox(
      color: VideoColors.stage,
      child: ratio < 1
          ? SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: ratio * 1000,
                  height: 1000,
                  child: playback.buildView(),
                ),
              ),
            )
          : Center(child: view),
    );
  }
}

class const _Poster({required final String? url}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final address = url;
    return ColoredBox(
      color: VideoColors.stage,
      child: address == null
          ? const _Illustration()
          : Image.network(
              address,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              gaplessPlayback: true,
              excludeFromSemantics: true,
              errorBuilder: (context, error, stack) => const _Illustration(),
              frameBuilder: (context, child, frame, sync) =>
                  frame == null && !sync ? const _Illustration() : child,
            ),
    );
  }
}

class const _Illustration() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsets.only(top: VideoLayout.posterTop),
        child: Opacity(
          opacity: .6,
          child: AspectRatio(aspectRatio: 1, child: ListingPlaceholder()),
        ),
      ),
    );
  }
}
