import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/brightness.dart';
import 'auth_style.dart';

class const AuthTopBar({
  super.key,
  final VoidCallback? onBack,
  final String? title,
  final double titleInset = 0,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final top = (MediaQuery.paddingOf(context).top - 10).clamp(52.0, 80.0);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: EgBrightness.pick(
        SystemUiOverlayStyle.dark,
        SystemUiOverlayStyle.light,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, top, 16, 4),
        child: Row(
          children: [
            if (onBack != null) ...[
              Semantics(
                button: true,
                label: 'Retour',
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: onBack,
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Center(
                      child: Icon(
                        AuthIcons.back,
                        size: 22,
                        color: AuthColors.accent,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(left: titleInset),
                child: title == null
                    ? const SizedBox(height: 44)
                    : Semantics(
                        header: true,
                        child: Text(
                          title!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AuthText.title26,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
