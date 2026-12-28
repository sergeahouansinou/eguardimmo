import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/state/load_state.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../kit/kit_buttons.dart';
import '../../kit/kit_controls.dart';
import '../../kit/kit_overlays.dart';
import '../../kit/kit_style.dart';
import '../viewmodels/mandate_files_viewmodel.dart';

typedef PickerLabel<T> = String Function(T option);

/// Feuille de choix à recherche : le serveur filtre, la feuille n'affiche que
/// ses premiers résultats.
Future<T?> showMandatePicker<T>(
  BuildContext context, {
  required String title,
  required String hint,
  required SearchOptionsViewModel<T> viewModel,
  required PickerLabel<T> titleOf,
  PickerLabel<T>? detailOf,
}) {
  unawaited(viewModel.search(''));
  return showKitSheet<T>(
    context,
    maxHeightFactor: .85,
    builder: (_) => _PickerBody<T>(
      title: title,
      hint: hint,
      viewModel: viewModel,
      titleOf: titleOf,
      detailOf: detailOf,
    ),
  );
}

class const _PickerBody<T>({
  required final String title,
  required final String hint,
  required final SearchOptionsViewModel<T> viewModel,
  required final PickerLabel<T> titleOf,
  required final PickerLabel<T>? detailOf,
}) extends StatefulWidget {
  @override
  State<_PickerBody<T>> createState() => _PickerBodyState<T>();
}

class _PickerBodyState<T>() extends State<_PickerBody<T>> {
  final _query = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _changed(String value) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => unawaited(widget.viewModel.search(value)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitSheetTitle(widget.title),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
          child: KitSearchField(
            controller: _query,
            onChanged: _changed,
            hint: widget.hint,
          ),
        ),
        Flexible(
          child: ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) {
              final state = viewModel.state;
              final items = state.dataOrNull;
              if (items == null) {
                return switch (state) {
                  Failed<List<T>>(:final message) => Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 16,
                    ),
                    child: Column(
                      spacing: 8,
                      children: [
                        Text(
                          message,
                          textAlign: TextAlign.center,
                          style: KitText.error,
                        ),
                        KitTextButton(
                          label: 'Réessayer',
                          onPressed: viewModel.load,
                        ),
                      ],
                    ),
                  ),
                  _ => const SizedBox(
                    height: 180,
                    child: Skeleton(kind: SkeletonKind.compact, bare: true),
                  ),
                };
              }
              if (items.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Aucun résultat. Modifiez la recherche.',
                    textAlign: TextAlign.center,
                    style: KitText.sub,
                  ),
                );
              }
              return SingleChildScrollView(
                child: Column(
                  children: [
                    for (final item in items)
                      KitSheetOption(
                        label: widget.titleOf(item),
                        detail: widget.detailOf?.call(item),
                        onTap: () => Navigator.of(context).pop(item),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
