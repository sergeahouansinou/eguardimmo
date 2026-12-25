import 'package:flutter/material.dart';

import 'auth_style.dart';

class const AuthButton({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
  final bool iconFirst = false,
  final bool loading = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: Opacity(
        opacity: onPressed == null ? 0.45 : 1,
        child: Material(
          color: AuthColors.accentFill,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onPressed : null,
            child: SizedBox(
              height: 40,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null && iconFirst && !loading) ...[
                      Icon(icon, size: 18, color: Colors.white),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AuthText.button,
                      ),
                    ),
                    if (loading) ...[
                      const SizedBox(width: 6),
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                    ] else if (icon != null && !iconFirst) ...[
                      const SizedBox(width: 6),
                      Icon(icon, size: 18, color: Colors.white),
                    ],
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

class const AuthTextButton({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
  final bool small = false,
  final bool bold = false,
  final bool wide = false,
  Color? color,
}) extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? AuthColors.accentDark;

  @override
  Widget build(BuildContext context) {
    final style =
        (bold
                ? AuthText.linkBold
                : (small ? AuthText.linkSmall : AuthText.link))
            .copyWith(color: color);
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: Opacity(
        opacity: onPressed == null ? 0.45 : 1,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(wide ? 20 : 8),
          child: SizedBox(
            height: wide ? 40 : (small ? 32 : 40),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: wide ? 8 : (small ? 4 : 6),
              ),
              child: Row(
                mainAxisSize: wide ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: wide ? 16 : 16, color: color),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: style,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
