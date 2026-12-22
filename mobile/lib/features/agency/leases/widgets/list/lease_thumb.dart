import 'package:flutter/material.dart';

import '../../../kit/kit_style.dart';
import 'lease_icons.dart';

class const LeaseThumb({super.key, final double size = 44})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: const LinearGradient(
            begin: Alignment(-.35, -1),
            end: Alignment(.35, 1),
            colors: [Color(0xFFEDF5F7), Color(0xFFDCE9ED)],
          ),
        ),
        child: Icon(
          LeaseIcons.house,
          size: size * .46,
          color: KitColors.accent.withValues(alpha: .75),
        ),
      ),
    );
  }
}
