import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/reauth/guarded_write.dart';
import '../../../../core/widgets/image_upload_zone.dart';
import '../../../../core/widgets/planche/planche.dart';
import '../../../auth/models/app_user.dart';
import '../../../auth/viewmodels/session_viewmodel.dart';
import '../../services/account_service.dart';

/// Photo de profil : ajout, remplacement ou retrait. Les planches ne dessinent
/// que les initiales ; la photo reste modifiable depuis l'avatar.
Future<void> showAvatarSheet(BuildContext context, {required AppUser user}) {
  final service = context.read<AccountService>();
  final session = context.read<SessionViewModel>();
  return showPlancheSheet<void>(
    context,
    title: 'Photo de profil',
    builder: (sheet) => _AvatarPanel(
      hasPhoto: user.avatarPath != null,
      upload: (bytes, mimeType) async {
        final outcome = await guardedWrite<AppUser>(
          sheet,
          () => service.uploadAvatar(bytes, mimeType: mimeType),
        );
        switch (outcome) {
          case GuardedDone<AppUser>(:final value?):
            session.replaceUser(value);
            if (sheet.mounted) Navigator.of(sheet).pop();
            return null;
          case GuardedRefused(:final message, :final fieldErrors):
            return fieldErrors['file']?.first ?? message;
          default:
            return null;
        }
      },
      remove: () async {
        final outcome = await guardedWrite<AppUser>(
          sheet,
          service.removeAvatar,
        );
        switch (outcome) {
          case GuardedDone<AppUser>(:final value?):
            session.replaceUser(value);
            if (sheet.mounted) Navigator.of(sheet).pop();
            return null;
          case GuardedRefused(:final message):
            return message;
          default:
            return null;
        }
      },
    ),
  );
}

class const _AvatarPanel({
  required final bool hasPhoto,
  required final Future<String?> Function(Uint8List bytes, String mimeType)
  upload,
  required final Future<String?> Function() remove,
}) extends StatefulWidget {
  @override
  State<_AvatarPanel> createState() => _AvatarPanelState();
}

class _AvatarPanelState() extends State<_AvatarPanel> {
  String? _failure;
  bool _removing = false;

  Future<void> _remove() async {
    final confirmed = await showPlancheConfirm(
      context,
      title: 'Retirer la photo ?',
      message: 'Vos initiales remplaceront votre photo de profil.',
      confirmLabel: 'Retirer',
      cancelLabel: 'Annuler',
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _removing = true;
      _failure = null;
    });
    final failure = await widget.remove();
    if (mounted) {
      setState(() {
        _removing = false;
        _failure = failure;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PlancheSheetPanel(
      children: [
        ImageUploadZone(
          title: widget.hasPhoto ? 'Changer la photo' : 'Ajouter une photo',
          hint: 'JPEG, PNG ou WebP, 2 Mo au plus.',
          upload: widget.upload,
        ),
        if (_failure case final message?)
          PlancheNote(
            text: message,
            icon: PlancheIcons.exclamationmarkTriangleFill,
            tone: PlancheTone.danger,
          ),
        if (widget.hasPhoto)
          PlancheButton(
            label: 'Retirer la photo',
            tone: PlancheButtonTone.danger,
            expanded: true,
            loading: _removing,
            onPressed: _remove,
          ),
      ],
    );
  }
}
