import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../models/listing_video.dart';
import 'video_playback.dart';

/// Lecteurs actifs du flux : celui de la page courante et, préchargés et en
/// pause, ceux de la précédente et de la suivante ; tous les autres sont
/// libérés. La lecture
/// s'arrête tant qu'une raison de pause est posée (onglet masqué, feuille
/// ouverte, application en arrière-plan) ou que l'utilisateur a mis en pause.
class VideoPlaybackPool(final VideoPlaybackFactory _factory)
    extends ChangeNotifier {
  final Map<String, VideoPlayback> _players = {};
  final Set<String> _userPaused = {};
  final Set<Object> _holds = {};
  final Set<String> _unplayable = {};
  String? _current;
  bool _disposed = false;

  VideoPlayback? playbackOf(String ref) => _players[ref];

  bool isUserPaused(String ref) => _userPaused.contains(ref);

  bool hasFailed(String ref) =>
      _unplayable.contains(ref) || (_players[ref]?.failed ?? false);

  void focus(List<ListingVideo> videos, int index) {
    if (_disposed) return;
    final wanted = <String, ListingVideo>{
      for (final offset in [-1, 0, 1])
        if (index + offset >= 0 && index + offset < videos.length)
          videos[index + offset].ref: videos[index + offset],
    };
    final current = index >= 0 && index < videos.length
        ? videos[index].ref
        : null;
    var changed = current != _current;
    _current = current;
    for (final ref in _players.keys.toList()) {
      if (!wanted.containsKey(ref)) {
        _release(ref);
        changed = true;
      }
    }
    for (final MapEntry(:key, :value) in wanted.entries) {
      if (_players.containsKey(key)) continue;
      final uri = Uri.tryParse(value.videoUrl);
      if (uri == null || !uri.isAbsolute) {
        changed = _unplayable.add(key) || changed;
        continue;
      }
      _start(key, _factory(uri));
      changed = true;
    }
    _apply();
    if (changed) notifyListeners();
  }

  void togglePause(String ref) {
    if (!_userPaused.remove(ref)) _userPaused.add(ref);
    _apply();
    notifyListeners();
  }

  void hold(Object reason) {
    if (_holds.add(reason)) _apply();
  }

  void release(Object reason) {
    if (_holds.remove(reason)) _apply();
  }

  /// Nouvelle tentative après un échec de lecture.
  void retry(ListingVideo video) {
    if (_disposed) return;
    final uri = Uri.tryParse(video.videoUrl);
    if (uri == null || !uri.isAbsolute) return;
    _release(video.ref);
    _unplayable.remove(video.ref);
    _start(video.ref, _factory(uri));
    notifyListeners();
  }

  void _start(String ref, VideoPlayback playback) {
    playback.addListener(_apply);
    _players[ref] = playback;
    unawaited(playback.prepare());
  }

  void _release(String ref) {
    _players.remove(ref)
      ?..removeListener(_apply)
      ..dispose();
  }

  void _apply() {
    if (_disposed) return;
    for (final MapEntry(:key, :value) in _players.entries) {
      final shouldPlay =
          key == _current && _holds.isEmpty && !_userPaused.contains(key);
      if (shouldPlay && value.ready && !value.playing) {
        unawaited(value.play());
      } else if (!shouldPlay && value.playing) {
        unawaited(value.pause());
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    for (final ref in _players.keys.toList()) {
      _release(ref);
    }
    super.dispose();
  }
}
