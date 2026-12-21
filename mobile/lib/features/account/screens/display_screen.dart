import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/sub_page_scaffold.dart';

class const DisplayScreen({super.key}) extends StatefulWidget {
  @override
  State<DisplayScreen> createState() => _DisplayScreenState();
}

class _DisplayScreenState() extends State<DisplayScreen> {
  static const _prefix = 'affichage.';
  bool _busy = false;

  Future<void> _reset() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    final preferences = await SharedPreferences.getInstance();
    final keys = [
      for (final key in preferences.getKeys())
        if (key.startsWith(_prefix)) key,
    ];
    for (final key in keys) {
      await preferences.remove(key);
    }
    if (!mounted) return;
    setState(() => _busy = false);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          keys.isEmpty ? 'Aucun réglage d’affichage à réinitialiser.' : 'Affichage des listes réinitialisé. Il s’applique à la prochaine ouverture de chaque liste.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SubPageScaffold(
      title: 'Langue et affichage',
      fallbackRoute: RouteName.account,
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        children: [
          const SectionLabel(title: 'Langue'),
          const RuledColumn(
            children: [
              KeyValueRow(label: 'Langue de l’application', value: 'Français'),
            ],
          ),
          const SizedBox(height: AppSpacing.section),
          const SectionLabel(title: 'Listes'),
          Text(
            'Le tri, les filtres et la densité choisis dans chaque liste sont mémorisés sur cet appareil.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: 'Réinitialiser l’affichage des listes',
            style: AppButtonStyle.outline,
            expanded: true,
            loading: _busy,
            onPressed: _reset,
          ),
        ],
      ),
    );
  }
}
