import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/ruled_facts.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/catalog_models.dart';
import '../viewmodels/property_viewmodel.dart';
import 'property_tile.dart';
import 'tag_wrap.dart';

class const PropertyOverviewTab({
  super.key,
  required final PropertyPage page,
  required final Future<void> Function() onRefresh,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final detail = page.detail;
    final address = detail.address;
    final archivedAt = detail.summary.archivedAt;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        children: [
          Text(detail.name, style: Theme.of(context).textTheme.titleLarge),
          if (error case final message?) ...[
            const SizedBox(height: AppSpacing.md),
            InlineMessage(message: message),
          ],
          const SizedBox(height: AppSpacing.xl),
          const SectionLabel(title: 'Bien'),
          RuledFacts(
            children: [
              KeyValueRow(label: 'Type', value: detail.type.label),
              KeyValueRow(
                label: 'Lots actifs',
                value: lotsLabel(detail.summary.activeUnitsCount),
              ),
              KeyValueRow(
                label: 'Statut',
                value: archivedAt == null
                    ? 'Actif'
                    : 'Archivé le ${Formatters.dateLong(archivedAt.toLocal())}',
                tone: archivedAt == null ? PillTone.success : PillTone.neutral,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.section),
          const SectionLabel(title: 'Adresse'),
          RuledFacts(
            children: [
              KeyValueRow(label: 'Rue', value: address.line1),
              if (address.line2 case final line? when line.trim().isNotEmpty)
                KeyValueRow(label: 'Complément', value: line),
              if (address.postalCode.isNotEmpty)
                KeyValueRow(label: 'Code postal', value: address.postalCode),
              KeyValueRow(label: 'Ville', value: address.city),
              KeyValueRow(label: 'Pays', value: address.countryName),
            ],
          ),
          if (detail.tags.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.section),
            const SectionLabel(title: 'Étiquettes'),
            TagWrap(detail.tags),
          ],
          if (page.fields.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.section),
            const SectionLabel(title: 'Informations complémentaires'),
            _Fields(page.fields),
          ],
          if (page.fieldsNotice case final notice?) ...[
            const SizedBox(height: AppSpacing.section),
            InlineMessage(message: notice, tone: PillTone.warning),
          ],
        ],
      ),
    );
  }
}

class const _Fields(final List<FieldValueText> fields) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RuledFacts(
    children: [
      for (final field in fields)
        KeyValueRow(label: field.label, value: field.text),
    ],
  );
}

class const FieldFacts(final List<FieldValueText> fields, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => _Fields(fields);
}
