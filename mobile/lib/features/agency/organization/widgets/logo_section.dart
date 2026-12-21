import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/reauth/guarded_write.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/image_upload_zone.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../profiles/viewmodels/profiles_viewmodel.dart';
import '../models/organization.dart';
import '../viewmodels/organization_viewmodel.dart';
import 'organization_write.dart';

class const LogoSection({
  super.key,
  required final Organization organization,
  required final ValueChanged<String?> onFailure,
}) extends StatefulWidget {
  @override
  State<LogoSection> createState() => _LogoSectionState();
}

class _LogoSectionState() extends State<LogoSection> {
  bool _removing = false;

  void _refreshProfiles() =>
      context.read<ProfilesViewModel>().load(keepPrevious: true).ignore();

  Future<String?> _upload(Uint8List bytes, String mimeType) async {
    final viewModel = context.read<OrganizationViewModel>();
    widget.onFailure(null);
    final outcome = await guardedWrite<Object>(
      context,
      () => viewModel.uploadLogo(bytes, mimeType: mimeType),
    );
    if (!mounted) return null;
    switch (outcome) {
      case GuardedDone():
        _refreshProfiles();
        return null;
      case GuardedRefused(:final message, :final fieldErrors):
        return fieldErrors['file']?.first ?? message;
      case GuardedCancelled():
        return null;
    }
  }

  Future<void> _remove() async {
    final viewModel = context.read<OrganizationViewModel>();
    final confirmed = await confirmAction(
      context,
      title: 'Supprimer le logo ?',
      message: 'Les initiales de l’agence remplaceront son logo.',
      confirmLabel: 'Supprimer',
      keepLabel: 'Conserver',
    );
    if (!confirmed || !mounted) return;
    setState(() => _removing = true);
    final removed = await organizationWrite<Object>(
      context,
      viewModel.removeLogo,
      onFailure: widget.onFailure,
    );
    if (!mounted) return;
    setState(() => _removing = false);
    if (removed) _refreshProfiles();
  }

  @override
  Widget build(BuildContext context) {
    final hasLogo = widget.organization.logoUrl != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Logo'),
        ImageUploadZone(
          title: hasLogo ? 'Changer le logo' : 'Ajouter un logo',
          hint: 'JPEG, PNG ou WebP, 2 Mo au plus, de 16 à 2000 pixels de côté.',
          maxDimension: 2000,
          upload: _upload,
        ),
        if (hasLogo) ...[
          const SizedBox(height: AppSpacing.md),
          AppButton(
            key: const ValueKey('remove-logo'),
            label: 'Supprimer le logo',
            style: AppButtonStyle.dangerOutline,
            loading: _removing,
            onPressed: _remove,
          ),
        ],
      ],
    );
  }
}
