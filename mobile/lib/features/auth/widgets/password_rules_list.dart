import 'package:flutter/material.dart';

import '../models/password_rules.dart';
import 'auth_style.dart';

class const PasswordRulesList({super.key, required final String value})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final rules = PasswordRules.check(value).toList();
    return Semantics(
      container: true,
      label: 'Règles du mot de passe',
      child: Column(
        children: [
          for (var i = 0; i < rules.length; i += 2) ...[
            if (i > 0) const SizedBox(height: 4),
            Row(
              children: [
                Expanded(child: _Rule(rules[i])),
                const SizedBox(width: 8),
                Expanded(
                  child: i + 1 < rules.length
                      ? _Rule(rules[i + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class const _Rule(final PasswordRule rule) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = rule.met ? AuthColors.accentDark : AuthColors.muted;
    return Row(
      children: [
        Icon(
          rule.met ? AuthIcons.checkCircle : AuthIcons.ring,
          size: 14,
          color: color,
          semanticLabel: rule.met ? 'Respectée' : 'À respecter',
        ),
        const SizedBox(width: 5),
        Expanded(
          child: Text(rule.label, style: AuthText.hint.copyWith(color: color)),
        ),
      ],
    );
  }
}
