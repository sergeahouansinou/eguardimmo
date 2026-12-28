import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../forms/select_field.dart';
import '../../shared/lookup_service.dart';
import '../../ui/ag_header_actions.dart';
import '../../ui/ag_registry.dart';
import '../../ui/ag_style.dart';
import '../models/property_contact.dart';
import '../services/catalog_service.dart';
import '../services/ownerships_service.dart';
import '../viewmodels/property_viewmodel.dart';
import '../viewmodels/unit_viewmodel.dart';
import '../viewmodels/write_guard.dart';
import 'contact_sheets.dart';
import 'lot_async_section.dart';
import 'lot_blocks.dart';
import 'lot_dialog.dart';
import 'lot_icons.dart';
import 'lot_toast.dart';
import 'ownership_sheets.dart';

/// Propriétaires en vigueur sur les lots, puis contacts du site (syndic,
/// assureur, artisans…).
class const PropertyOwnersTab({
  super.key,
  required final String propertyId,
  required final bool canWrite,
  final bool canAddOwner = false,
  final List<OwnedUnit> units = const [],
}) extends StatefulWidget {
  @override
  State<PropertyOwnersTab> createState() => _PropertyOwnersTabState();
}

class _PropertyOwnersTabState() extends State<PropertyOwnersTab> {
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
        final confirmed = await showLotDialog(
          context,
          title: 'Retirer ce contact ?',
          icon: LotIcons.alert,
          tone: AgColors.error,
          message:
              '${contact.partyName} ne sera plus lié à ce bien. Sa fiche contact reste intacte.',
          cancelLabel: 'Non',
          confirmLabel: 'Oui, retirer',
          destructive: true,
        );
        if (!confirmed || !mounted) return;
        final outcome = await contacts.remove(contact);
        if (!mounted) return;
        if (outcome is WriteRejected) {
          showLotToast(context, outcome.message, error: true);
        } else if (outcome is WriteSaved) {
          showLotToast(context, 'Contact retiré');
        }
    }
  }

  Future<void> _add() {
    final contacts = context.read<PropertyContactsViewModel>();
    return showAddContactSheet(
      context,
      contacts: contacts,
      lookup: context.read<LookupService>(),
      catalog: context.read<CatalogService>(),
      organization: contacts.organization,
      propertyId: widget.propertyId,
    );
  }

  Future<void> _addOwner() async {
    final owners = context.read<PropertyOwnersViewModel>();
    final lookup = context.read<LookupService>();
    var unit = widget.units.singleOrNull?.id;
    if (unit == null) {
      final picked = await showSelectSheet<String>(
        context,
        title: 'Lot concerné',
        options: [
          for (final owned in widget.units)
            SelectOption(value: owned.id, label: 'Lot ${owned.reference}'),
        ],
      );
      unit = picked?.value;
    }
    if (unit == null || !mounted) return;
    final ownerships = OwnershipsViewModel(
      context.read<OwnershipsService>(),
      owners.organization,
      unit,
    );
    await showAddOwnershipSheet(
      context,
      ownerships: ownerships,
      lookup: lookup,
    );
    ownerships.dispose();
    if (mounted) await owners.load();
  }

  @override
  Widget build(BuildContext context) {
    final owners = context.watch<PropertyOwnersViewModel>();
    final contacts = context.watch<PropertyContactsViewModel>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        LotSectionTitle(
          'Propriétaires',
          trailing: widget.canAddOwner && widget.units.isNotEmpty
              ? _AddButton(
                  tooltip: 'Ajouter un propriétaire',
                  onPressed: _addOwner,
                )
              : null,
        ),
        LotAsyncSection<PropertyOwnersPage>(
          state: owners.state,
          onRetry: owners.load,
          builder: (context, page) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              if (page.rows.isEmpty)
                AgEmpty(
                  title: 'Aucun propriétaire renseigné',
                  icon: LotIcons.tenant,
                  message: widget.units.isEmpty
                      ? 'Créez un lot pour renseigner son propriétaire.'
                      : 'Les propriétaires se renseignent lot par lot.',
                )
              else
                AgRegistre(
                  children: [for (final row in page.rows) _OwnerLine(row)],
                ),
              if (page.namesNotice case final notice?)
                Text(
                  notice,
                  style: AgText.of(12, 16, color: AgColors.warningDark),
                ),
            ],
          ),
        ),
        LotSectionTitle(
          'Contacts du site',
          trailing: widget.canWrite
              ? _AddButton(tooltip: 'Ajouter un contact', onPressed: _add)
              : null,
        ),
        LotAsyncSection<List<PropertyContact>>(
          state: contacts.state,
          onRetry: contacts.load,
          builder: (context, list) => list.isEmpty
              ? const AgEmpty(
                  title: 'Aucun contact lié à ce bien',
                  icon: LotIcons.contactOffice,
                  message: 'Syndic, assureur, artisan…',
                )
              : AgRegistre(
                  children: [
                    for (final contact in list)
                      _ContactLine(contact, onTap: () => _open(contact)),
                  ],
                ),
        ),
      ],
    );
  }
}

class const _AddButton({
  required final String tooltip,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerRight,
    child: AgIconAction(
      icon: Icons.add_rounded,
      tooltip: tooltip,
      onPressed: onPressed,
    ),
  );
}

class const _OwnerLine(final PropertyOwnerRow row) extends StatelessWidget {
  static String _initials(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final letters = words.take(2).map((w) => w.characters.first.toUpperCase());
    return letters.isEmpty ? '?' : letters.join();
  }

  @override
  Widget build(BuildContext context) {
    final name = row.partyName ?? 'Propriétaire';
    final ownership = row.ownership;
    final since = Formatters.dateLong(ownership.validFrom);
    final subtitle =
        '${ownership.nature.label} · depuis $since · lot ${row.unitReference}';
    return Semantics(
      label: '$name, $subtitle, ${ownership.shareText}',
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            spacing: 12,
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AgColors.card,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: EgBrightness.pick(
                      const Color(0xFFBFD8DF),
                      EgTokens.darkBorderToggle,
                    ),
                    width: 1.5,
                  ),
                ),
                child: Text(
                  _initials(name),
                  style: AgText.of(
                    12,
                    16,
                    weight: FontWeight.w600,
                    color: AgColors.accentDark,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: AgText.of(14, 20, weight: FontWeight.w600),
                    ),
                    Text(subtitle, style: AgText.small),
                  ],
                ),
              ),
              Text(
                ownership.shareText,
                style: AgText.of(15, 20, weight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _ContactLine(
  final PropertyContact contact, {
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final name = contact.partyAnonymized
        ? 'Contact anonymisé'
        : contact.partyName;
    final category = contact.category?.label ?? 'Sans catégorie';
    final craft = contact.category?.semanticKey == 'craftsman';
    return Semantics(
      button: true,
      label: '$name, $category, ${contact.scope}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              spacing: 12,
              children: [
                Icon(
                  craft ? LotIcons.contactCraft : LotIcons.contactOffice,
                  size: 20,
                  color: AgColors.muted,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: AgText.of(14, 20, weight: FontWeight.w600),
                      ),
                      Text('$category · ${contact.scope}', style: AgText.small),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
