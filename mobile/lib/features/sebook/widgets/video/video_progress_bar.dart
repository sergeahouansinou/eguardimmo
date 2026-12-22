import 'package:flutter/material.dart';

import 'video_playback.dart';
import 'video_style.dart';

/// Filet de 3 px au pied de la page : avancement réel de la lecture.
class const VideoProgressBar({
  super.key,
  required final VideoPlayback? playback,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final source = playback;
    return ExcludeSemantics(
      child: SizedBox(
        height: VideoLayout.progressHeight,
        child: DecoratedBox(
          decoration: const BoxDecoration(color: VideoColors.progressTrack),
          child: source == null
              ? null
              : ListenableBuilder(
                  listenable: source,
                  builder: (context, _) => Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: source.progress,
                      heightFactor: 1,
                      child: const ColoredBox(color: VideoColors.accent),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
