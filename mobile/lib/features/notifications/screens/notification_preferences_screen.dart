import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/display/list_display_options.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/inline_message.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../../auth/widgets/session_gate.dart';
import '../models/notification_preferences.dart';
import '../viewmodels/preferences_viewmodel.dart';

class const NotificationPreferencesScreen({super.key}) extends StatefulWidget {
  @override
  State<NotificationPreferencesScreen> createState() => _State();
}

class _State() extends State<NotificationPreferencesScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PreferencesViewModel>();
    return SubPageScaffold(
      title: 'Préférences de notification',
      fallbackRoute: RouteName.account,
      body: SessionGate(
        signedOutMessage: 'Connectez-vous pour régler vos notifications.',
        builder: (context, _) => AsyncBody<NotificationPreferences>(
          skeleton: SkeletonKind.list,
          state: viewModel.state,
          onRetry: viewModel.load,
          isEmpty: (data) => data.types.isEmpty,
          emptyMessage: 'Aucune notification n’est configurable.',
          builder: (context, data) => RefreshIndicator(
            onRefresh: viewModel.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.screenGutter),
              children: [
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Rechercher un type d’alerte',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
                const SizedBox(height: AppSpacing.md),
                if (viewModel.failure case final failure?) ...[
                  InlineMessage(message: failure),
                  const SizedBox(height: AppSpacing.md),
                ],
                ..._groups(context, viewModel, data),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _groups(
    BuildContext context,
    PreferencesViewModel viewModel,
    NotificationPreferences data,
  ) {
    final needle = ListDisplaySpec.fold(_query.trim());
    final widgets = <Widget>[];
    for (final MapEntry(:key, :value) in data.byGroup.entries) {
      final matching = [
        for (final type in value)
          if (needle.isEmpty ||
              ListDisplaySpec.fold(type.label).contains(needle))
            type,
      ];
      if (matching.isEmpty) continue;
      widgets
        ..add(SectionLabel(title: key))
        ..add(
          RuledGroup(
            children: [
              for (final type in matching)
                _TypeRow(preference: type, viewModel: viewModel),
            ],
          ),
        )
        ..add(const SizedBox(height: AppSpacing.lg));
    }
    if (widgets.isEmpty) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Text(
            'Aucun type d’alerte ne correspond.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: context.palette.textMuted),
          ),
        ),
      );
    }
    return widgets;
  }
}

class const _TypeRow({
  required final TypePreference preference,
  required final PreferencesViewModel viewModel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(preference.label, style: Theme.of(context).textTheme.labelLarge),
          for (final setting in preference.channels)
            _ChannelSwitch(
              preference: preference,
              setting: setting,
              viewModel: viewModel,
            ),
        ],
      ),
    );
  }
}

class const _ChannelSwitch({
  required final TypePreference preference,
  required final ChannelSetting setting,
  required final PreferencesViewModel viewModel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final busy = viewModel.isSaving(preference.type, setting.channel);
    final label = '${setting.channel.label} : ${preference.label}';
    return MergeSemantics(
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: Text(setting.channel.label),
        subtitle: setting.locked
            ? const Text('Obligatoire pour ce type d’alerte')
            : null,
        secondary: Semantics(label: label),
        value: setting.enabled,
        onChanged: setting.locked || busy
            ? null
            : (value) => viewModel.toggle(preference, setting.channel, value),
      ),
    );
  }
}
