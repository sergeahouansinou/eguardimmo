import 'package:flutter/material.dart';

import '../../models/listing_video.dart';
import 'video_actions.dart';
import 'video_info.dart';
import 'video_playback_pool.dart';
import 'video_progress_bar.dart';
import 'video_stage.dart';
import 'video_states.dart';
import 'video_style.dart';

class const VideoPageActions({
  required final VoidCallback onAgency,
  required final VoidCallback onLike,
  required final VoidCallback onComments,
  required final VoidCallback onSave,
  required final VoidCallback onShare,
  required final VoidCallback onMore,
  required final VoidCallback onOpenListing,
}) {}

/// Une page plein écran du flux : image, dégradé bas, lecture au toucher,
/// colonne d'actions, bloc d'information et barre de progression.
class const VideoPage({
  super.key,
  required final ListingVideo video,
  required final VideoPlaybackPool pool,
  required final VideoPageActions actions,
}) extends StatefulWidget {
  @override
  State<VideoPage> createState() => _VideoPageState();
}

class _VideoPageState() extends State<VideoPage> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final video = widget.video;
    final pool = widget.pool;
    final actions = widget.actions;
    final bottom =
        MediaQuery.paddingOf(context).bottom + VideoLayout.aboveTabBar;
    return Semantics(
      container: true,
      label: 'Vidéo : ${video.listing.title}',
      child: ColoredBox(
        color: VideoColors.stage,
        child: LayoutBuilder(
          builder: (context, box) => ListenableBuilder(
            listenable: pool,
            builder: (context, _) {
              final playback = pool.playbackOf(video.ref);
              return ListenableBuilder(
                listenable: playback ?? pool,
                builder: (context, _) {
                  final paused = pool.isUserPaused(video.ref);
                  final failed = pool.hasFailed(video.ref);
                  final infoHeight =
                      box.maxHeight - bottom - VideoLayout.headerReserve;
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      VideoStage(
                        posterUrl: video.posterUrl,
                        playback: playback,
                      ),
                      const _Shade(),
                      Semantics(
                        button: true,
                        label: paused ? 'Lire la vidéo' : 'Mettre en pause',
                        excludeSemantics: true,
                        onTap: () => pool.togglePause(video.ref),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => pool.togglePause(video.ref),
                        ),
                      ),
                      if (paused && !failed) const _PlayMark(),
                      if (failed)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'La vidéo n’a pas pu être lue.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 18 / 13,
                                    color: VideoColors.white92,
                                  ),
                                ),
                                VideoTextButton(
                                  label: 'Réessayer',
                                  onTap: () => pool.retry(video),
                                ),
                              ],
                            ),
                          ),
                        ),
                      Positioned(
                        right: VideoLayout.actionsInset,
                        bottom: bottom,
                        child: VideoActions(
                          video: video,
                          onAgency: actions.onAgency,
                          onLike: actions.onLike,
                          onComments: actions.onComments,
                          onSave: actions.onSave,
                          onShare: actions.onShare,
                          onMore: actions.onMore,
                        ),
                      ),
                      Positioned(
                        left: VideoLayout.infoLeft,
                        right: VideoLayout.infoRight,
                        bottom: bottom,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: infoHeight < 0 ? 0 : infoHeight,
                          ),
                          child: SingleChildScrollView(
                            reverse: true,
                            physics: const NeverScrollableScrollPhysics(),
                            child: VideoInfo(
                              video: video,
                              expanded: _expanded,
                              onToggleCaption: () =>
                                  setState(() => _expanded = !_expanded),
                              onOpenListing: actions.onOpenListing,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: VideoProgressBar(playback: playback),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class const _Shade() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Align(
      alignment: Alignment.bottomCenter,
      child: IgnorePointer(
        child: FractionallySizedBox(
          heightFactor: .6,
          widthFactor: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x00000000), Color(0xE0000000)],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const _PlayMark() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: SizedBox.square(
            dimension: 60,
            child: Center(
              child: Padding(
                padding: EdgeInsets.only(left: 3),
                child: Icon(
                  VideoIcons.play,
                  size: 28,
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
