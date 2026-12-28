import 'package:flutter/material.dart';

import '../../../core/routes/app_routes.dart';
import '../../sebook/widgets/home/home_style.dart';

/// Double flèche des en-têtes racines, à gauche de la cloche : ouvre le choix
/// de l'espace.
class const SpaceSwitchButton({super.key, final Color? color})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Changer d’espace',
    child: Semantics(
      button: true,
      label: 'Changer d’espace',
      excludeSemantics: true,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () =>
            Navigator.of(context).pushNamed<Object?>(RouteName.spaceChoice),
        child: SizedBox.square(
          dimension: 44,
          child: Icon(
            Icons.swap_horiz_rounded,
            size: 24,
            color: color ?? HomeColors.text2,
          ),
        ),
      ),
    ),
  );
}
