import 'package:flutter/material.dart';

import 'planche_style.dart';

enum PlancheAvatarSize(final double dimension, final double fontSize) {
  small(32, 12),
  regular(44, 15),
  conversation(48, 16),
  large(56, 18),
}

/// Avatar à initiales : `.av` 44 px, `.sm` 32 px, `.avl` 56 px.
class const PlancheAvatar({
  super.key,
  required final String initials,
  final PlancheAvatarSize size = PlancheAvatarSize.regular,
  final String? semanticLabel,
}) extends StatelessWidget {
  /// Deux initiales au plus, en majuscules (« Koffi Adjovi » donne « KA »).
  static String initialsOf(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    return words.take(2).map((w) => w.substring(0, 1).toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final large = size == PlancheAvatarSize.large;
    return Semantics(
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      child: Container(
        width: size.dimension,
        height: size.dimension,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: large ? PlancheColors.avatarLargeFill : PlancheColors.white,
          border: large
              ? null
              : Border.all(color: PlancheColors.avatarBorder, width: 1.5),
        ),
        child: Text(
          initials,
          maxLines: 1,
          style: TextStyle(
            fontSize: size.fontSize,
            fontWeight: FontWeight.w600,
            color: PlancheColors.accentDark,
          ),
        ),
      ),
    );
  }
}
