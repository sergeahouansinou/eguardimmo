import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/state/load_state.dart';
import '../../../core/widgets/active_polling.dart';
import '../viewmodels/videos_viewmodel.dart';
import '../widgets/home/home_header.dart';
import '../widgets/video/video_feed.dart';
import '../widgets/video/video_playback.dart';
import '../widgets/video/video_playback_pool.dart';
import '../widgets/video/video_states.dart';
import '../widgets/video/video_style.dart';

/// Onglet Vidéos : flux vertical plein écran des vidéos d'annonces, sous un
/// en-tête translucide et au-dessus de la barre d'onglets.
class const VideosScreen({super.key}) extends StatefulWidget {
  @override
  State<VideosScreen> createState() => _VideosScreenState();
}

class _VideosScreenState() extends State<VideosScreen> {
  static const _hidden = Object();

  late final VideoPlaybackPool _pool;

  @override
  void initState() {
    super.initState();
    _pool = VideoPlaybackPool(context.read<VideoPlaybackFactory>());
    final videos = context.read<VideosViewModel>();
    if (videos.state.dataOrNull == null && !videos.state.isLoading) {
      scheduleMicrotask(videos.load);
    }
  }

  @override
  void dispose() {
    _pool.dispose();
    super.dispose();
  }

  void _onActive(bool active) =>
      active ? _pool.release(_hidden) : _pool.hold(_hidden);

  Widget _body(VideosViewModel videos) {
    final feed = videos.state.dataOrNull;
    if (feed != null) {
      return feed.items.isEmpty
          ? VideoEmpty(onRefresh: videos.load)
          : VideoFeedView(feed: feed, pool: _pool);
    }
    return switch (videos.state) {
      Failed(:final message) => VideoFailure(
        message: message,
        onRetry: videos.load,
      ),
      _ => const VideoLoading(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final videos = context.watch<VideosViewModel>();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ActivePolling(
        onActiveChanged: _onActive,
        child: Scaffold(
          backgroundColor: VideoColors.backdrop,
          body: Stack(
            fit: StackFit.expand,
            children: [
              _body(videos),
              const Positioned(top: 0, left: 0, right: 0, child: _Header()),
            ],
          ),
        ),
      ),
    );
  }
}

class const _Header() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x99000000), Color(0x00000000)],
        ),
      ),
      child: SafeArea(bottom: false, child: HomeHeader(onDark: true)),
    );
  }
}
