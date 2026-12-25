import 'package:flutter/material.dart';

import '../../../../../core/theme/brightness.dart';
import '../../../../../core/theme/tokens.dart';
import '../../../kit/kit_style.dart';

/// Barre d'onglets défilante du contrat (.tbs.sc) : 44 px, filet d'accent
/// sous l'onglet choisi ; déborde de 10 px de chaque côté de la gouttière.
class const LeaseTabBar({
  super.key,
  required final List<String> labels,
  required final int selected,
  required final ValueChanged<int> onChanged,
}) extends StatefulWidget {
  @override
  State<LeaseTabBar> createState() => _LeaseTabBarState();
}

class _LeaseTabBarState() extends State<LeaseTabBar> {
  final _controller = ScrollController();
  late final List<GlobalKey> _keys = List.generate(
    widget.labels.length,
    (_) => GlobalKey(),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _reveal(int index) {
    final context = _keys[index].currentContext;
    if (context == null) return;
    Scrollable.ensureVisible(
      context,
      duration: const Duration(milliseconds: 200),
      alignment: .5,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Sections du contrat',
      child: SizedBox(
        height: 44,
        child: LayoutBuilder(
          builder: (context, box) => OverflowBox(
            minWidth: box.maxWidth + 20,
            maxWidth: box.maxWidth + 20,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: EgBrightness.pick(
                      const Color(0xFFD9E1E3),
                      EgTokens.darkBorderDefault,
                    ),
                  ),
                ),
              ),
              child: SingleChildScrollView(
                controller: _controller,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    for (var i = 0; i < widget.labels.length; i++)
                      _Tab(
                        key: _keys[i],
                        label: widget.labels[i],
                        selected: i == widget.selected,
                        onTap: () {
                          widget.onChanged(i);
                          _reveal(i);
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const _Tab({
  super.key,
  required final String label,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 44,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? KitColors.text : KitColors.muted,
                ),
              ),
            ),
            if (selected)
              Positioned(
                left: 8,
                right: 8,
                bottom: 0,
                height: 2,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: KitColors.accent,
                    borderRadius: const BorderRadius.all(Radius.circular(2)),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
