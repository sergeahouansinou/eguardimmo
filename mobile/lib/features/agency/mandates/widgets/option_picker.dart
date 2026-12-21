import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/register_row.dart';
import '../models/mandate_options.dart';
import '../viewmodels/mandate_files_viewmodel.dart';

typedef OptionLabel<T> = String Function(T option);

/// Sélecteur à recherche : le serveur filtre, l'écran ne présente que ses
/// 25 premiers résultats et invite à affiner au-delà.
Future<T?> showOptionPicker<T>(
  BuildContext context, {
  required String title,
  required String hint,
  required SearchOptionsViewModel<T> viewModel,
  required OptionLabel<T> titleOf,
  OptionLabel<T>? subtitleOf,
}) {
  unawaited(viewModel.search(''));
  return showAppSheet<T>(
    context,
    builder: (_) => OptionPickerSheet<T>(
      title: title,
      hint: hint,
      viewModel: viewModel,
      titleOf: titleOf,
      subtitleOf: subtitleOf,
    ),
  );
}

class const OptionPickerSheet<T>({
  super.key,
  required final String title,
  required final String hint,
  required final SearchOptionsViewModel<T> viewModel,
  required final OptionLabel<T> titleOf,
  final OptionLabel<T>? subtitleOf,
}) extends StatefulWidget {
  @override
  State<OptionPickerSheet<T>> createState() => _OptionPickerSheetState<T>();
}

class _OptionPickerSheetState<T>() extends State<OptionPickerSheet<T>> {
  final _query = TextEditingController();
  Timer? _debounce;
  String _last = '';

  @override
  void initState() {
    super.initState();
    _query.addListener(() {
      if (_query.text == _last) return;
      _last = _query.text;
      _changed(_last);
    });
  }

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
        Semantics(
          header: true,
          child: Text(
            widget.title,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Recherche',
          placeholder: widget.hint,
          controller: _query,
          textInputAction: TextInputAction.search,
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: 280,
          child: ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) => AsyncBody<List<T>>(
              state: viewModel.state,
              onRetry: viewModel.load,
              isEmpty: (items) => items.isEmpty,
              emptyMessage: 'Aucun résultat. Modifiez la recherche.',
              builder: (context, items) => ListView(
                children: [
                  for (final item in items)
                    RegisterRow(
                      title: widget.titleOf(item),
                      subtitle: widget.subtitleOf?.call(item),
                      onTap: () => Navigator.of(context).pop(item),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

String partyKindText(PartyOption party) =>
    party.isCompany ? 'Société' : 'Particulier';
