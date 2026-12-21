import 'package:flutter/material.dart';

import '../../../core/widgets/app_icon_button.dart';

/// Champ de recherche de la boîte : la requête part à la validation ou au
/// toucher de la loupe ; la croix efface la recherche.
class const InboxSearchField({
  super.key,
  required final String initial,
  required final ValueChanged<String> onSearch,
}) extends StatefulWidget {
  @override
  State<InboxSearchField> createState() => _InboxSearchFieldState();
}

class _InboxSearchFieldState() extends State<InboxSearchField> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    widget.onSearch('');
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      textInputAction: TextInputAction.search,
      maxLength: 100,
      buildCounter: (
        context, {
        required currentLength,
        required isFocused,
        required maxLength,
      }) => null,
      onSubmitted: widget.onSearch,
      decoration: InputDecoration(
        hintText: 'Rechercher un nom ou un sujet',
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: _controller,
          builder: (context, value, _) => value.text.isEmpty
              ? AppIconButton(
                  icon: Icons.search_rounded,
                  tooltip: 'Rechercher',
                  onPressed: () => widget.onSearch(_controller.text),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Effacer la recherche',
                      onPressed: _clear,
                    ),
                    AppIconButton(
                      icon: Icons.search_rounded,
                      tooltip: 'Rechercher',
                      onPressed: () => widget.onSearch(_controller.text),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
