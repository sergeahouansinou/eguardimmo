import 'package:flutter/material.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/ruled_facts.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../models/portfolio.dart';

class const PropertyDetailScreen({
  super.key,
  required final AgencyProperty property,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final address = property.address;
    return SubPageScaffold(
      title: 'Bien',
      fallbackRoute: RouteName.agencyPortfolio,
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        children: [
          Text(property.name, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.xl),
          const SectionLabel(title: 'Bien'),
          RuledFacts(
            children: [
              KeyValueRow(label: 'Type', value: property.kind.label),
              KeyValueRow(
                label: 'Lots actifs',
                value: '${property.activeUnits}',
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.section),
          const SectionLabel(title: 'Adresse'),
          RuledFacts(
            children: [
              KeyValueRow(label: 'Rue', value: address.line1),
              if (address.line2 case final line?)
                KeyValueRow(label: 'Complément', value: line),
              KeyValueRow(label: 'Code postal', value: address.postalCode),
              KeyValueRow(label: 'Ville', value: address.city),
            ],
          ),
        ],
      ),
    );
  }
}
