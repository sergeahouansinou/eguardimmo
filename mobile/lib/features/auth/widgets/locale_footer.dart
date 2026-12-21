import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/auth_preferences_viewmodel.dart';
import 'auth_style.dart';
import 'locale_sheets.dart';

class const LocaleFooter({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<AuthPreferencesViewModel>();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 4,
        children: [
          Semantics(
            label: 'Pays : ${prefs.country.name}',
            button: true,
            excludeSemantics: true,
            child: _FooterLink(
              icon: AuthIcons.flag,
              label: prefs.country.name,
              onPressed: () async {
                final picked = await showCountrySheet(
                  context,
                  selected: prefs.country,
                );
                if (picked != null) await prefs.selectCountry(picked);
              },
            ),
          ),
          Semantics(
            label: 'Langage : ${prefs.language.label}',
            button: true,
            excludeSemantics: true,
            child: _FooterLink(
              icon: AuthIcons.globe,
              label: prefs.language.label,
              onPressed: () async {
                final picked = await showLanguageSheet(
                  context,
                  selected: prefs.language,
                );
                if (picked != null) await prefs.selectLanguage(picked);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class const _FooterLink({
  required final IconData icon,
  required final String label,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onPressed,
    borderRadius: BorderRadius.circular(8),
    child: SizedBox(
      height: 32,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: AuthColors.muted),
            Text(label, style: AuthText.footer),
          ],
        ),
      ),
    ),
  );
}
