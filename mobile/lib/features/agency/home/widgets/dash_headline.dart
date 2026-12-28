import 'package:flutter/material.dart';

import '../../ui/ag_style.dart';

String _late(int count) =>
    count > 1 ? 'locataires en retard' : 'locataire en retard';

String _renew(int count) =>
    count > 1 ? 'baux à renouveler' : 'bail à renouveler';

/// Phrase d'accueil : les deux nombres montent de 0 à leur valeur en 900 ms,
/// sauf si le système demande de réduire les animations.
class const DashHeadline({
  super.key,
  required final String? firstName,
  required final int? late,
  required final int? renew,
}) extends StatefulWidget {
  @override
  State<DashHeadline> createState() => _DashHeadlineState();
}

class _DashHeadlineState()
    extends State<DashHeadline>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (!_controller.isAnimating && _controller.value == 0) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  TextSpan _number(int value, Color ink, Color mark) => TextSpan(
    text: '${(value * _curve.value).round()}',
    style: TextStyle(color: ink, backgroundColor: mark),
  );

  @override
  Widget build(BuildContext context) {
    final base = AgText.of(22, 30, weight: FontWeight.w600, spacing: -.44);
    final late = widget.late;
    final renew = widget.renew;
    final name = widget.firstName;
    return AnimatedBuilder(
      animation: _curve,
      builder: (context, _) {
        final greeting = name == null ? 'Bonjour' : 'Bonjour $name,';
        final figures = Text.rich(
          TextSpan(
            style: base,
            children: [
              if (late != null) ...[
                _number(late, AgColors.error, const Color(0x1FB42318)),
                TextSpan(text: ' ${_late(late)}'),
              ],
              if (renew != null) ...[
                if (late != null) const TextSpan(text: ', '),
                _number(renew, AgColors.warningDark, const Color(0x331A6F84)),
                TextSpan(text: ' ${_renew(renew)}'),
              ],
              const TextSpan(text: '.'),
            ],
          ),
        );
        // Au-delà de ce grossissement, la phrase reprend la ligne au lieu de rétrécir.
        final fits = MediaQuery.textScalerOf(context).scale(1) <= 1.3;
        return Semantics(
          header: true,
          label: [
            name == null ? 'Bonjour' : 'Bonjour $name',
            if (late != null) '$late ${_late(late)}',
            if (renew != null) '$renew ${_renew(renew)}',
          ].join(', '),
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(greeting, style: base),
              if (late != null || renew != null)
                fits
                    ? FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: figures,
                      )
                    : figures,
            ],
          ),
        );
      },
    );
  }
}
