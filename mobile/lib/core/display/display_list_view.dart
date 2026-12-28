import 'package:flutter/material.dart';

import '../state/load_state.dart';
import '../theme/app_spacing.dart';
import '../widgets/async_body.dart';
import '../widgets/ruled.dart';
import '../widgets/skeleton.dart';
import '../widgets/state_message.dart';
import 'display_bar.dart';
import 'list_display_controller.dart';
import 'list_display_options.dart';

typedef DisplayItemBuilder<T> = Widget Function(
  BuildContext context,
  T item,
  DisplayMode mode,
);

/// Liste rafraîchissable à affichage modifiable : barre de recherche et
/// d'affichage fixée en haut, éléments filtrés et triés selon le choix de
/// l'utilisateur. En mode liste ou compact les lignes partagent un seul
/// cadre ; en mode cartes chacune a le sien. [itemBuilder] renvoie le
/// contenu adapté au mode (une `InfoCard` convient aux trois).
class const DisplayListView<T>({
  super.key,
  required final ListDisplayController<T> controller,
  required final LoadState<List<T>> state,
  required final Future<void> Function() onRefresh,
  required final String emptyMessage,
  required final DisplayItemBuilder<T> itemBuilder,
  final String noMatchMessage = 'Aucun élément ne correspond à ces critères.',
  final List<Widget> header = const [],
  final Widget? barTrailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final all = state.dataOrNull;
        final shown = all == null ? null : controller.apply(all);
        final options = controller.options;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (barTrailing != null || (all != null && all.isNotEmpty))
              DisplayBar<T>(
                controller: controller,
                shown: shown?.length,
                total: all?.length,
                trailing: barTrailing,
              ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: onRefresh,
                child: AsyncBody<List<T>>(
                  state: state,
                  onRetry: onRefresh,
                  isEmpty: (items) => items.isEmpty,
                  emptyMessage: emptyMessage,
                  skeleton: SkeletonKind.list,
                  builder: (context, _) => shown!.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [StateMessage(message: noMatchMessage)],
                        )
                      : _Items<T>(
                          items: shown,
                          mode: options.mode,
                          header: header,
                          itemBuilder: itemBuilder,
                        ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class const _Items<T>({
  required final List<T> items,
  required final DisplayMode mode,
  required final List<Widget> header,
  required final DisplayItemBuilder<T> itemBuilder,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cards = mode == DisplayMode.cards;
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenGutter,
        AppSpacing.md,
        AppSpacing.screenGutter,
        AppSpacing.screenGutter + MediaQuery.paddingOf(context).bottom,
      ),
      itemCount: header.length + items.length,
      itemBuilder: (context, index) {
        if (index < header.length) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: header[index],
          );
        }
        final at = index - header.length;
        final child = itemBuilder(context, items[at], mode);
        if (cards) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: at == items.length - 1 ? 0 : AppSpacing.md,
            ),
            child: child,
          );
        }
        return RuledItem(
          position: RuledPosition.of(at, items.length),
          child: child,
        );
      },
    );
  }
}
