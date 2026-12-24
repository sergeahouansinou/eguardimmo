import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../auth/widgets/require_sign_in.dart';
import '../../models/listing_video.dart';
import '../../viewmodels/videos_viewmodel.dart';
import '../home/home_toast.dart';
import 'video_comments_sheet.dart';
import 'video_options_sheet.dart';
import 'video_page.dart';
import 'video_playback_pool.dart';

/// Flux vertical paginé : une vidéo par écran, lecture de la page courante,
/// préchargement de la suivante et actions du compte.
class const VideoFeedView({
  super.key,
  required final VideoFeed feed,
  required final VideoPlaybackPool pool,
}) extends StatefulWidget {
  @override
  State<VideoFeedView> createState() => _VideoFeedViewState();
}

class _VideoFeedViewState() extends State<VideoFeedView> {
  static const _prefetchFromEnd = 3;

  final _pages = PageController();
  final _sheetHold = Object();
  int _index = 0;

  List<ListingVideo> get _items => widget.feed.items;

  VideosViewModel get _videos => context.read<VideosViewModel>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus());
  }

  @override
  void didUpdateWidget(VideoFeedView oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus());
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _focus() {
    if (!mounted || _items.isEmpty) return;
    if (_index >= _items.length) _index = _items.length - 1;
    widget.pool.focus(_items, _index);
  }

  Future<void> _onPage(int index) async {
    _index = index;
    _focus();
    if (index < _items.length - _prefetchFromEnd) return;
    final failure = await _videos.loadMore();
    if (failure != null && mounted) _warn(failure);
  }

  void _warn(String message) => showHomeToast(context, message, warning: true);

  Future<bool> _account() async {
    final videos = _videos;
    if (!await requireSignIn(context) || !mounted) return false;
    await videos.settled;
    return mounted;
  }

  Future<void> _like(ListingVideo video) async {
    if (!await _account()) return;
    final failure = await _videos.toggleLike(video.ref);
    if (failure != null && mounted) _warn(failure);
  }

  Future<void> _save(ListingVideo video) async {
    if (!await _account()) return;
    final failure = await _videos.toggleSave(video.ref);
    if (failure != null && mounted) _warn(failure);
  }

  Future<void> _share(ListingVideo video) async {
    if (!await _account()) return;
    final shared = await _videos.share(video.ref);
    if (!mounted) return;
    final url = shared.url;
    if (url == null) {
      _warn(shared.failure ?? 'Le lien n’a pas pu être copié.');
      return;
    }
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) showHomeToast(context, 'Lien de la vidéo copié');
  }

  Future<T> _holding<T>(Future<T> Function() open) async {
    widget.pool.hold(_sheetHold);
    try {
      return await open();
    } finally {
      widget.pool.release(_sheetHold);
    }
  }

  Future<void> _comments(ListingVideo video) =>
      _holding(() => showVideoComments(context, video: video));

  Future<void> _more(ListingVideo video) async {
    final option = await _holding(
      () => showVideoOptionsSheet(context, mine: video.mine),
    );
    if (option == null || !mounted) return;
    final reason = option.report;
    if (reason != null) {
      if (!await _account()) return;
      final failure = await _videos.report(video.ref, reason);
      if (!mounted) return;
      if (failure == null) {
        showHomeToast(context, 'Signalement envoyé');
      } else {
        _warn(failure);
      }
    } else if (option.delete) {
      final failure = await _videos.remove(video.ref);
      if (!mounted) return;
      if (failure == null) {
        showHomeToast(context, 'Vidéo supprimée');
      } else {
        _warn(failure);
      }
    }
  }

  void _openAgency(VideoAgency agency) {
    final ref = agency.ref;
    if (ref == null) return;
    Navigator.pushNamed<Object?>(
      context,
      RouteName.agency,
      arguments: AgencyArgs(ref),
    );
  }

  void _openListing(ListingVideo video) => Navigator.pushNamed<Object?>(
    context,
    RouteName.listing,
    arguments: ListingArgs(video.listing.ref),
  );

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return PageView.builder(
      controller: _pages,
      scrollDirection: Axis.vertical,
      itemCount: items.length,
      onPageChanged: _onPage,
      findChildIndexCallback: (key) {
        if (key is! ValueKey<String>) return null;
        final index = items.indexWhere((video) => video.ref == key.value);
        return index < 0 ? null : index;
      },
      itemBuilder: (context, index) {
        final video = items[index];
        return VideoPage(
          key: ValueKey(video.ref),
          video: video,
          pool: widget.pool,
          actions: VideoPageActions(
            onAgency: () => _openAgency(video.agency),
            onLike: () => _like(video),
            onComments: () => _comments(video),
            onSave: () => _save(video),
            onShare: () => _share(video),
            onMore: () => _more(video),
            onOpenListing: () => _openListing(video),
          ),
        );
      },
    );
  }
}
