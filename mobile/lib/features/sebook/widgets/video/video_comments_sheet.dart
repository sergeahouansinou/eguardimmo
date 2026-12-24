import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/state/load_state.dart';
import '../../../auth/widgets/require_sign_in.dart';
import '../../models/listing_video.dart';
import '../../models/video_comment.dart';
import '../../services/videos_service.dart';
import '../../viewmodels/video_comments_viewmodel.dart';
import '../../viewmodels/videos_viewmodel.dart';
import 'video_comment_composer.dart';
import 'video_comment_tile.dart';
import 'video_pulse.dart';
import 'video_sheet.dart';
import 'video_style.dart';

Future<void> showVideoComments(
  BuildContext context, {
  required ListingVideo video,
}) {
  final service = context.read<VideosService>();
  final videos = context.read<VideosViewModel>();
  return showVideoSheet<void>(
    context,
    builder: (_) => ChangeNotifierProvider(
      create: (_) => VideoCommentsViewModel(
        service,
        video.ref,
        onTotal: (total) => videos.setCommentCount(video.ref, total),
      )..load(),
      child: const VideoCommentsSheet(),
    ),
  );
}

class const VideoCommentsSheet({super.key}) extends StatefulWidget {
  @override
  State<VideoCommentsSheet> createState() => _VideoCommentsSheetState();
}

class _VideoCommentsSheetState() extends State<VideoCommentsSheet> {
  static const _height = 560.0;
  static const _framing = 34.0;

  final _draft = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_nearEnd);
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_nearEnd)
      ..dispose();
    _focus.dispose();
    _draft.dispose();
    super.dispose();
  }

  void _nearEnd() {
    if (_scroll.position.extentAfter < 160) {
      context.read<VideoCommentsViewModel>().loadMore();
    }
  }

  Future<void> _send() async {
    final comments = context.read<VideoCommentsViewModel>();
    if (_draft.text.trim().isEmpty) return;
    if (!await requireSignIn(context) || !mounted) return;
    final sent = await comments.send(_draft.text);
    if (!sent || !mounted) return;
    _draft.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _reply(VideoCommentsViewModel comments, VideoComment comment) {
    comments.startReply(comment);
    _focus.requestFocus();
  }

  double _sheetHeight(BuildContext context) {
    final media = MediaQuery.of(context);
    final room =
        media.size.height - media.viewInsets.bottom - media.padding.top - 28;
    final height = [
      _height,
      media.size.height * .88,
      room,
    ].reduce((a, b) => a < b ? a : b);
    return (height - _framing).clamp(0, _height);
  }

  @override
  Widget build(BuildContext context) {
    final comments = context.watch<VideoCommentsViewModel>();
    final page = comments.state.dataOrNull;
    return SizedBox(
      height: _sheetHeight(context),
      child: Semantics(
        scopesRoute: true,
        explicitChildNodes: true,
        label: 'Commentaires',
        child: Column(
          children: [
            _Header(total: page?.total ?? 0),
            Expanded(
              child: _Body(
                comments: comments,
                scroll: _scroll,
                onReply: (c) => _reply(comments, c),
              ),
            ),
            if (comments.error != null && page != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    comments.error!,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 16 / 12,
                      color: VideoColors.errorText,
                    ),
                  ),
                ),
              ),
            VideoCommentComposer(
              controller: _draft,
              focus: _focus,
              replyTo: comments.replyTo?.authorName,
              limit: comments.draftLimit,
              sending: comments.sending,
              onCancelReply: comments.cancelReply,
              onSend: _send,
            ),
          ],
        ),
      ),
    );
  }
}

class const _Header({required final int total}) extends StatelessWidget {
  String get _title => switch (total) {
    0 => 'Commentaires',
    1 => '1 commentaire',
    _ => '$total commentaires',
  };

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                _title,
                style: const TextStyle(
                  fontSize: 15,
                  height: 20 / 15,
                  fontWeight: FontWeight.w600,
                  color: VideoColors.white,
                ),
              ),
            ),
          ),
          Tooltip(
            message: 'Fermer',
            child: Semantics(
              button: true,
              label: 'Fermer',
              excludeSemantics: true,
              child: InkResponse(
                onTap: () => Navigator.of(context).pop(),
                radius: 22,
                child: const SizedBox.square(
                  dimension: 40,
                  child: Icon(
                    VideoIcons.close,
                    size: 20,
                    color: VideoColors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class const _Body({
  required final VideoCommentsViewModel comments,
  required final ScrollController scroll,
  required final ValueChanged<VideoComment> onReply,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final page = comments.state.dataOrNull;
    if (page == null) {
      return switch (comments.state) {
        Failed(:final message) => _Message(
          text: message,
          action: 'Réessayer',
          onAction: comments.load,
        ),
        _ => const _Loading(),
      };
    }
    if (page.items.isEmpty) {
      return const _Message(text: 'Aucun commentaire pour le moment');
    }
    return ListView.separated(
      controller: scroll,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: page.items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final comment = page.items[index];
        return VideoCommentTile(
          key: ValueKey(comment.id),
          comment: comment,
          onReply: () => onReply(comment),
          onDelete: () => comments.remove(comment),
        );
      },
    );
  }
}

class const _Message({
  required final String text,
  final String? action,
  final VoidCallback? onAction,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                height: 16 / 12,
                color: VideoColors.white62,
              ),
            ),
            if (action != null)
              TextButton(
                onPressed: onAction,
                style: TextButton.styleFrom(
                  foregroundColor: VideoColors.white,
                  minimumSize: const Size(0, 40),
                ),
                child: Text(action!),
              ),
          ],
        ),
      ),
    );
  }
}

class const _Loading() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Chargement des commentaires',
      liveRegion: true,
      child: ExcludeSemantics(
        child: VideoPulse(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              spacing: 14,
              children: [
                for (var row = 0; row < 3; row++)
                  const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 10,
                    children: [
                      VideoBone(height: 32, width: 32, radius: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 6,
                          children: [
                            VideoBone(height: 12, width: 120),
                            VideoBone(height: 14),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
