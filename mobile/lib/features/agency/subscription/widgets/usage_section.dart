import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/ruled_facts.dart';
import '../models/quota_usage.dart';
import 'quota_meter.dart';

class const UsageSection({super.key, required final List<QuotaUsage> usage})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (usage.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Utilisation'),
        RuledFacts(
          children: [for (final entry in usage) QuotaMeter(usage: entry)],
        ),
        const SizedBox(height: AppSpacing.section),
      ],
    );
  }
}
