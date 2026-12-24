import 'package:eguardimmo/features/sebook/widgets/video/video_playback.dart';
import 'package:flutter/widgets.dart';

/// Lecteur simulé : aucune lecture réelle, l'état se pilote à la main.
class FakeVideoPlayback(final Uri source, {final bool failsToPrepare = false})
    extends ChangeNotifier
    implements VideoPlayback {
  bool _ready = false;
  bool _failed = false;
  bool _playing = false;
  bool disposed = false;
  double _progress = 0;
  int plays = 0;
  int pauses = 0;

  @override
  bool get ready => _ready;

  @override
  bool get failed => _failed;

  @override
  bool get playing => _playing;

  @override
  double get progress => _progress;

  @override
  double get aspectRatio => 9 / 16;

  set progress(double value) {
    _progress = value;
    notifyListeners();
  }

  @override
  Future<void> prepare() async {
    if (failsToPrepare) {
      _failed = true;
    } else {
      _ready = true;
    }
    notifyListeners();
  }

  @override
  Future<void> play() async {
    plays++;
    _playing = true;
    notifyListeners();
  }

  @override
  Future<void> pause() async {
    pauses++;
    _playing = false;
    notifyListeners();
  }

  @override
  Widget buildView() => const SizedBox.expand(key: Key('lecture-simulee'));

  @override
  void dispose() {
    disposed = true;
    super.dispose();
  }
}

/// Fabrique de lecteurs simulés : garde la trace de chacun pour les assertions.
class FakeVideoPlaybacks({final Set<String> failing = const {}}) {
  final List<FakeVideoPlayback> created = [];

  FakeVideoPlayback call(Uri source) {
    final playback = FakeVideoPlayback(
      source,
      failsToPrepare: failing.contains(source.toString()),
    );
    created.add(playback);
    return playback;
  }

  FakeVideoPlayback? of(String url) {
    for (final playback in created.reversed) {
      if (playback.source.toString() == url && !playback.disposed) {
        return playback;
      }
    }
    return null;
  }

  Iterable<FakeVideoPlayback> get alive => created.where((p) => !p.disposed);
}
