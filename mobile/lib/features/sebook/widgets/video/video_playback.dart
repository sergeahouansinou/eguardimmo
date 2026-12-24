import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/services/app_logger.dart';

/// Lecteur d'une vidéo : fine abstraction sur `video_player`, remplaçable par
/// un faux dans les tests (aucune vraie lecture hors de l'application).
abstract interface class VideoPlayback() implements Listenable {
  bool get ready;

  bool get failed;

  bool get playing;

  /// Avancement de 0 à 1.
  double get progress;

  double get aspectRatio;

  Future<void> prepare();

  Future<void> play();

  Future<void> pause();

  Widget buildView();

  void dispose();
}

typedef VideoPlaybackFactory = VideoPlayback Function(Uri source);

VideoPlayback networkVideoPlayback(Uri source) => NetworkVideoPlayback(source);

/// Lecture réseau en boucle et muette : la maquette n'a aucun bouton de son.
class NetworkVideoPlayback(
  final Uri source, {
  final AppLogger _logger = const AppLogger(),
}) extends ChangeNotifier implements VideoPlayback {
  late final VideoPlayerController _controller =
      VideoPlayerController.networkUrl(
        source,
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
  bool _failed = false;
  bool _disposed = false;

  @override
  bool get ready => _controller.value.isInitialized && !_failed;

  @override
  bool get failed => _failed || _controller.value.hasError;

  @override
  bool get playing => _controller.value.isPlaying;

  @override
  double get progress {
    final total = _controller.value.duration.inMilliseconds;
    if (total <= 0) return 0;
    return (_controller.value.position.inMilliseconds / total).clamp(0.0, 1.0);
  }

  @override
  double get aspectRatio => ready && _controller.value.aspectRatio > 0
      ? _controller.value.aspectRatio
      : 9 / 16;

  @override
  Future<void> prepare() async {
    if (source.scheme != 'https' && AppConfig.current.requiresHttps()) {
      _failed = true;
      _notify();
      return;
    }
    _controller.addListener(_notify);
    try {
      await _controller.initialize();
      await _controller.setLooping(true);
      await _controller.setVolume(0);
    } on Exception catch (error) {
      _logger.warning('Lecture de vidéo impossible', error: error);
      _failed = true;
    }
    _notify();
  }

  @override
  Future<void> play() => ready ? _controller.play() : Future<void>.value();

  @override
  Future<void> pause() => ready ? _controller.pause() : Future<void>.value();

  @override
  Widget buildView() => VideoPlayer(_controller);

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _controller.removeListener(_notify);
    _controller.dispose();
    super.dispose();
  }
}
