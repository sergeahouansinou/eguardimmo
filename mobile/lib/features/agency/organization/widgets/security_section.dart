import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../models/organization.dart';
import '../viewmodels/organization_viewmodel.dart';
import 'organization_write.dart';

class const SecuritySection({
  super.key,
  required final Organization organization,
  required final bool canEdit,
  required final ValueChanged<String?> onFailure,
}) extends StatefulWidget {
  @override
  State<SecuritySection> createState() => _SecuritySectionState();
}

class _SecuritySectionState() extends State<SecuritySection> {
  bool _busy = false;

  Future<void> _toggle(bool enabled) async {
    final viewModel = context.read<OrganizationViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    if (enabled) {
      final confirmed = await confirmAction(
        context,
        title: 'Exiger la double authentification ?',
        message: 'Plus aucun membre sans double authentification ne pourra accéder à l’agence, vous compris. Chaque membre doit l’avoir activée avant.',
        confirmLabel: 'Exiger',
        keepLabel: 'Annuler',
        destructive: false,
      );
      if (!confirmed || !mounted) return;
    }
    setState(() => _busy = true);
    final saved = await organizationWrite<Object>(
      context,
      () => viewModel.requireTwoFactor(enabled),
      onFailure: widget.onFailure,
      reauth: true,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (saved) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            enabled
                ? 'Double authentification exigée pour l’équipe.'
                : 'Double authentification facultative.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final exigent = widget.organization.twoFactorRequired;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Sécurité de l’équipe'),
        RuledGroup(
          children: [
            if (widget.canEdit)
              MergeSemantics(
                child: SwitchListTile(
                  title: const Text(
                    'Exiger la double authentification pour toute l’équipe',
                  ),
                  subtitle: Text(
                    exigent
                        ? 'Chaque membre doit avoir activé la double authentification.'
                        : 'Chaque membre choisit d’activer la sienne ou non.',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: context.palette.textMuted),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  value: exigent,
                  onChanged: _busy ? null : _toggle,
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: KeyValueRow(
                  label: 'Double authentification exigée',
                  value: exigent ? 'Oui' : 'Non',
                ),
              ),
          ],
        ),
      ],
    );
  }
}
