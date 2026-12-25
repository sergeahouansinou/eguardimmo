import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/services/app_logger.dart';
import '../../../core/services/attachment_picker.dart';
import '../../../core/services/photo_picker.dart';
import '../../../core/state/async_view_model.dart';
import '../../../core/widgets/planche/planche.dart';
import '../messages_copy.dart';
import '../models/attachment_rules.dart';
import '../models/thread.dart';
import '../viewmodels/thread_viewmodel.dart';
import 'attach_sheet.dart';
import 'attachment_tray.dart';
import 'compose_bar.dart';

/// Bas de l'écran d'un fil : la saisie, ou la raison honnête pour laquelle
/// elle n'est pas proposée (mandant sur mobile, fil fermé ou restreint).
class const ThreadComposerArea({
  super.key,
  required final ThreadViewModel viewModel,
  required final ThreadSummary summary,
}) extends StatefulWidget {
  @override
  State<ThreadComposerArea> createState() => _ThreadComposerAreaState();
}

class _ThreadComposerAreaState() extends State<ThreadComposerArea> {
  final _controller = TextEditingController();
  List<PickedAttachment> _files = const [];

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _canSend => _controller.text.trim().isNotEmpty;

  Future<void> _send() async {
    if (!_canSend) {
      if (_files.isNotEmpty) {
        showPlancheToast(
          context,
          'Ajoutez un message pour accompagner vos pièces jointes.',
          warning: true,
        );
      }
      return;
    }
    final sent = await widget.viewModel.send(
      _controller.text,
      attachments: _files,
    );
    if (sent && mounted) {
      _controller.clear();
      setState(() => _files = const []);
    }
  }

  void _remove(PickedAttachment file) => setState(
    () => _files = [
      for (final f in _files)
        if (f != file) f,
    ],
  );

  void _add(List<PickedAttachment> picked) {
    if (picked.isEmpty) return;
    final room = AttachmentRules.maxFiles - _files.length;
    if (picked.length > room) {
      showPlancheToast(
        context,
        '${AttachmentRules.maxFiles} fichiers au plus par message',
        warning: true,
      );
    }
    final merged = [..._files, ...picked.take(room < 0 ? 0 : room)];
    final problem = AttachmentRules.problem(merged);
    if (problem != null) {
      showPlancheToast(context, problem, warning: true);
      return;
    }
    setState(() => _files = merged);
  }

  Future<void> _choose() async {
    final choice = await showAttachSheet(context);
    if (choice == null || !mounted) return;
    switch (choice) {
      case AttachChoice.camera:
        await _photo(PhotoSource.camera);
      case AttachChoice.gallery:
        await _photo(PhotoSource.gallery);
      case AttachChoice.document:
        await _document();
    }
  }

  Future<void> _photo(PhotoSource source) async {
    try {
      final photo = await context.read<PhotoPicker>().pick(source);
      if (photo == null || !mounted) return;
      _add([(bytes: photo.bytes, name: photo.name, mimeType: 'image/jpeg')]);
    } on Exception catch (error, stack) {
      _pickFailed(error, stack);
    }
  }

  Future<void> _document() async {
    try {
      final picked = await context.read<AttachmentPicker>().pick(
        extensions: const {'pdf'},
      );
      if (mounted) _add(picked);
    } on Exception catch (error, stack) {
      _pickFailed(error, stack);
    }
  }

  void _pickFailed(Object error, StackTrace stack) {
    const AppLogger().error(
      'Choix de pièce jointe impossible',
      error: error,
      stack: stack,
    );
    if (mounted) {
      showPlancheToast(context, AsyncViewModel.genericFailure, warning: true);
    }
  }

  String? _readOnlyReason() {
    final scope = widget.viewModel.scope;
    final summary = widget.summary;
    if (!scope.canWrite) {
      return 'Dans votre espace propriétaire, cette conversation est en lecture seule : vous pouvez la relire, sans y répondre.';
    }
    if (scope.isStaff || summary.canReply) return null;
    if (summary.isClosed) {
      return 'Cette conversation est fermée : vous pouvez la relire, sans y répondre.';
    }
    if (summary.mutedUntil != null) {
      return 'L’agence a restreint l’envoi de messages sur cette conversation : vous pouvez encore la lire.';
    }
    return 'Cette conversation est en lecture seule : vous pouvez la relire, sans y répondre.';
  }

  @override
  Widget build(BuildContext context) {
    final reason = _readOnlyReason();
    if (reason != null) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: PlancheNote(icon: PlancheIcons.infoCircle, text: reason),
        ),
      );
    }
    final viewModel = widget.viewModel;
    final scope = viewModel.scope;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!scope.isStaff)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Text(notANoticeText, style: PlancheText.t3),
          ),
        if (viewModel.sendError case final error?)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: PlancheNote(
              icon: PlancheIcons.exclamationmarkCircle,
              tone: PlancheTone.danger,
              text: error,
            ),
          ),
        if (scope.canAttach && _files.isNotEmpty)
          AttachmentTray(
            files: _files,
            enabled: !viewModel.sending,
            onRemove: _remove,
            onAdd: _choose,
          ),
        ComposeBar(
          controller: _controller,
          canSend: _canSend,
          sending: viewModel.sending,
          canAttach: scope.canAttach,
          onSend: _send,
          onAttach: _choose,
          onShoot: () => _photo(PhotoSource.camera),
        ),
      ],
    );
  }
}
