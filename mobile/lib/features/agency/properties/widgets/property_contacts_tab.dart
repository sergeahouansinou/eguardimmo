import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/ruled.dart';
import '../models/property_contact.dart';
import '../viewmodels/property_viewmodel.dart';
import '../viewmodels/write_guard.dart';
import 'contact_sheets.dart';

class const PropertyContactsTab({super.key, required final bool canWrite})
    extends StatefulWidget {
  @override
  State<PropertyContactsTab> createState() => _PropertyContactsTabState();
}

class _PropertyContactsTabState() extends State<PropertyContactsTab> {
  String? _error;

  Future<void> _open(PropertyContact contact) async {
    final contacts = context.read<PropertyContactsViewModel>();
    final action = await showContactDetail(
      context,
      contact,
      canWrite: widget.canWrite,
    );
    if (!mounted || action == null) return;
    switch (action) {
      case ContactAction.openUnit:
        final unitId = contact.unitId;
        if (unitId != null) {
          await Navigator.pushNamed<Object?>(
            context,
            RouteName.agencyUnit,
            arguments: ResourceArgs(unitId),
          );
        }
      case ContactAction.remove:
        final confirmed = await confirmAction(
          context,
          title: 'Retirer ce contact ?',
          message:
              '${contact.partyName} ne sera plus lié à ce bien. Sa fiche contact reste intacte.',
          confirmLabel: 'Retirer',
          keepLabel: 'Conserver',
        );
        if (!confirmed) return;
        final outcome = await contacts.remove(contact);
        if (!mounted) return;
        setState(
          () => _error = outcome is WriteRejected ? outcome.message : null,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final contacts = context.watch<PropertyContactsViewModel>();
    return RefreshIndicator(
      onRefresh: contacts.load,
      child: AsyncBody<List<PropertyContact>>(
        state: contacts.state,
        onRetry: contacts.load,
        isEmpty: (list) => list.isEmpty,
        emptyMessage:
            'Aucun contact lié à ce bien : syndic, assureur, artisan…',
        builder: (context, list) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.screenGutter),
          children: [
            if (_error case final message?) ...[
              InlineMessage(message: message),
              const SizedBox(height: AppSpacing.md),
            ],
            for (final (index, contact) in list.indexed)
              RuledItem(
                position: RuledPosition.of(index, list.length),
                child: InfoCard(
                  onTap: () => _open(contact),
                  child: _ContactLine(contact),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class const _ContactLine(final PropertyContact contact)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                contact.partyAnonymized
                    ? 'Contact anonymisé'
                    : contact.partyName,
                style: theme.textTheme.labelLarge,
              ),
              Text(
                [
                  contact.category?.label ?? 'Sans catégorie',
                  contact.scope,
                ].join(' · '),
                style: theme.textTheme.bodySmall?.copyWith(color: p.textMuted),
              ),
            ],
          ),
        ),
        Icon(
          Icons.chevron_right_rounded,
          size: AppSpacing.icon,
          color: p.textMuted,
        ),
      ],
    );
  }
}
