import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/utils/formatters.dart';
import '../../ui/ag_map.dart';
import '../../ui/ag_registry.dart';
import '../../ui/ag_style.dart';
import '../models/lot_args.dart';
import '../models/occupancy.dart';
import '../viewmodels/property_occupancy.dart';
import '../viewmodels/property_viewmodel.dart';
import '../viewmodels/unit_list_viewmodel.dart';
import 'lot_blocks.dart';
import 'lot_controls.dart';
import 'lot_icons.dart';
import 'lot_toast.dart';
import 'property_quick_actions.dart';

/// Aperçu : actions rapides, identité et chiffres du bien, locataires en
/// place et emplacement.
class const PropertyOverviewTab({
  super.key,
  required final PropertyPage page,
  required final List<UnitRow> rows,
  required final PropertyOccupancy occupancy,
  required final bool canWrite,
  required final VoidCallback? onRestore,
  required final Future<void> Function() onEdit,
}) extends StatelessWidget {
  Future<void> _share(BuildContext context) async {
    final detail = page.detail;
    await Clipboard.setData(
      ClipboardData(text: '${detail.name}, ${detail.address.oneLine}'),
    );
    if (context.mounted) showLotToast(context, 'Adresse du bien copiée');
  }

  void _open(BuildContext context, String route, Object arguments) =>
      Navigator.pushNamed<Object?>(context, route, arguments: arguments);

  @override
  Widget build(BuildContext context) {
    final detail = page.detail;
    final id = detail.id;
    final leases = [
      for (final row in rows)
        if (row.occupancy?.lease case final lease?)
          if (!row.unit.isArchived &&
              (lease.phase == OccupancyPhase.running ||
                  lease.phase == OccupancyPhase.notice ||
                  lease.phase == OccupancyPhase.upcoming))
            lease,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        PropertyQuickActions([
          PropertyQuickAction(
            icon: LotIcons.lots,
            label: 'Lots',
            onTap: () =>
                _open(context, RouteName.agencyPropertyUnits, ResourceArgs(id)),
          ),
          PropertyQuickAction(
            icon: LotIcons.photos,
            label: 'Photos',
            onTap: () => _open(
              context,
              RouteName.agencyPropertyGallery,
              ResourceArgs(id),
            ),
          ),
          PropertyQuickAction(
            icon: LotIcons.listing,
            label: 'Annonce',
            onTap: () => _open(
              context,
              RouteName.agencyListingActions,
              ListingActionsArgs(propertyId: id, propertyName: detail.name),
            ),
          ),
          PropertyQuickAction(
            icon: LotIcons.share,
            label: 'Partager',
            onTap: () => _share(context),
          ),
          if (canWrite)
            PropertyQuickAction(
              icon: LotIcons.edit,
              label: 'Modifier',
              onTap: onEdit,
            ),
        ]),
        _Identity(page: page, occupancy: occupancy),
        for (final lease in leases) _TenantCard(lease: lease),
        const LotSectionTitle('Emplacement'),
        _Location(address: detail.address.oneLine),
        if (detail.isArchived && canWrite && onRestore != null)
          LotTextLink(
            label: 'Restaurer ce bien',
            icon: LotIcons.restore,
            onTap: onRestore,
          ),
      ],
    );
  }
}

class const _Identity({
  required final PropertyPage page,
  required final PropertyOccupancy occupancy,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final detail = page.detail;
    final archivedAt = detail.summary.archivedAt;
    final surface = occupancy.surfaceHundredths == 0
        ? '—'
        : Formatters.surface(occupancy.surfaceHundredths);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 2,
          children: [
            LotBadge(detail.type.label, tone: LotBadgeTone.ok),
            if (occupancy.heroLabel case final label?)
              LotBadge(label, tone: LotBadgeTone.info),
            if (archivedAt != null)
              LotBadge(
                'Archivé le ${Formatters.dateLong(archivedAt.toLocal())}',
                tone: LotBadgeTone.neutral,
              ),
          ],
        ),
        Semantics(
          header: true,
          child: Text(
            detail.name,
            style: AgText.of(17, 22, weight: FontWeight.w700),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            const Icon(LotIcons.pinSmall, size: 15, color: AgColors.text2),
            Expanded(
              child: Text(
                detail.address.oneLine,
                style: AgText.of(13, 18, color: AgColors.text2),
              ),
            ),
          ],
        ),
        LayoutBuilder(
          builder: (context, box) {
            final cells = [
              ('Lots actifs', '${occupancy.active}'),
              ('Occupés', '${occupancy.occupied}'),
              ('Libres', '${occupancy.free}'),
              ('Pièces', occupancy.rooms == null ? '—' : '${occupancy.rooms}'),
              ('Surface', surface),
              ('Photos', '${occupancy.photos}'),
            ];
            final width = (box.maxWidth - 12) / 3;
            return Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final (label, value) in cells)
                  SizedBox(
                    width: width,
                    child: LotFactCell(label: label, value: value),
                  ),
              ],
            );
          },
        ),
        const AgHairline(),
        if (detail.tags.isNotEmpty) ...[
          Text(
            'Étiquettes',
            style: AgText.of(
              12,
              16,
              weight: FontWeight.w500,
              color: AgColors.text2,
            ),
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [for (final tag in detail.tags) LotTagChip(tag.name)],
          ),
        ],
        if (page.fields.isNotEmpty) ...[
          Text(
            'Informations complémentaires',
            style: AgText.of(
              12,
              16,
              weight: FontWeight.w500,
              color: AgColors.text2,
            ),
          ),
          for (final field in page.fields)
            LotFactLine(label: field.label, value: field.text),
        ],
        if (page.fieldsNotice case final notice?)
          Text(notice, style: AgText.of(12, 16, color: AgColors.warningDark)),
      ],
    );
  }
}

class const _TenantCard({required final OccupancyLease lease})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tenant = lease.tenants.isEmpty ? null : lease.tenants.first;
    final phase = lease.phase;
    final tone = switch (phase) {
      OccupancyPhase.notice => AgTone.error,
      OccupancyPhase.upcoming => AgTone.info,
      _ => AgTone.ok,
    };
    final names = lease.tenants.isEmpty
        ? 'Locataire non renseigné'
        : lease.tenants
              .map((t) => t.isAnonymized ? 'Contact anonymisé' : t.displayName)
              .join(', ');
    return Semantics(
      button: tenant != null,
      label: '$names, ${phase?.label ?? ''}',
      excludeSemantics: true,
      child: InkWell(
        onTap: tenant == null || tenant.isAnonymized
            ? null
            : () => Navigator.pushNamed<Object?>(
                context,
                RouteName.agencyTenant,
                arguments: ResourceArgs(tenant.id),
              ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              spacing: 10,
              children: [
                const Icon(
                  LotIcons.tenant,
                  size: 20,
                  color: AgColors.accentDark,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        phase == OccupancyPhase.upcoming
                            ? 'Locataire à venir'
                            : 'Locataire actif',
                        style: AgText.tiny,
                      ),
                      Text(
                        names,
                        style: AgText.of(14, 20, weight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                if (phase != null)
                  Text(
                    phase.label,
                    style: AgText.of(
                      12,
                      16,
                      weight: FontWeight.w600,
                      color: tone.color,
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

class const _Location({required final String address}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(10),
    child: SizedBox(
      height: 120,
      child: AgMapCanvas(
        pin: const Offset(.5, .62),
        semanticLabel: 'Carte schématique : $address',
      ),
    ),
  );
}
