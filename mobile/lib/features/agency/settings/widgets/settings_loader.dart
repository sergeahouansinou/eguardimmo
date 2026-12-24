import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/state/load_state.dart';
import '../../org_ui/ag_async.dart';
import '../../org_ui/ag_page.dart';
import '../models/settings_data.dart';
import '../viewmodels/settings_viewmodel.dart';

/// Chargement et échec d'un écran de paramètres ; une fois les données là,
/// [builder] rend la page complète.
class const SettingsLoader({
  super.key,
  required final String title,
  required final Widget Function(BuildContext context, SettingsData data)
  builder,
  final bool root = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SettingsViewModel>();
    final data = viewModel.state.dataOrNull;
    if (data != null) return builder(context, data);
    return AgPage(
      title: title,
      root: root,
      children: [
        switch (viewModel.state) {
          Failed<SettingsData>(:final message) => AgFailure(
            message: message,
            onRetry: viewModel.load,
          ),
          _ => const AgLoading(),
        },
      ],
    );
  }
}
