import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/planche/planche.dart';
import '../../../auth/models/auth_language.dart';
import '../country_flag.dart';

extension LanguageNames on AuthLanguage {
  String get nativeName => switch (this) {
    AuthLanguage.fr => 'Français',
    AuthLanguage.en => 'English',
  };

  String get otherName => switch (this) {
    AuthLanguage.fr => 'French',
    AuthLanguage.en => 'Anglais',
  };

  String get flagCode => switch (this) {
    AuthLanguage.fr => 'FR',
    AuthLanguage.en => CountryFlag.english,
  };
}

/// Feuille « Choisir la langue » (`.lng-sh`) : carte flottante de 22 px de
/// rayon, deux options de 64 px.
Future<AuthLanguage?> showLanguageSheet(
  BuildContext context, {
  required AuthLanguage current,
}) => showModalBottomSheet<AuthLanguage>(
  context: context,
  isScrollControlled: true,
  useRootNavigator: true,
  backgroundColor: Colors.transparent,
  barrierColor: PlancheColors.scrim,
  elevation: 0,
  builder: (sheet) => Padding(
    padding: EdgeInsets.fromLTRB(
      PlancheLayout.screenInset,
      0,
      PlancheLayout.screenInset,
      18 + MediaQuery.paddingOf(sheet).bottom,
    ),
    child: _LanguagePanel(current: current),
  ),
);

class const _LanguagePanel({required final AuthLanguage current})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: PlancheColors.card,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2E14202A),
            blurRadius: 28,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Choisir la langue', style: PlancheText.sheetTitle),
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          'L’application s’affiche dans la langue choisie.',
                          style: PlancheText.t2,
                        ),
                      ),
                    ],
                  ),
                ),
                _CloseButton(onTap: () => Navigator.of(context).pop()),
              ],
            ),
            const SizedBox(height: 16),
            Column(
              spacing: 10,
              children: [
                for (final language in AuthLanguage.values)
                  _LanguageOption(
                    language: language,
                    selected: language == current,
                    onTap: () => Navigator.of(context).pop(language),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class const _CloseButton({required final VoidCallback onTap})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheTappable(
      onTap: onTap,
      semanticLabel: 'Fermer',
      focusRadius: 16,
      builder: (context, pressed) => Opacity(
        opacity: pressed ? .6 : 1,
        child: Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: EgBrightness.pick(
              const Color(0xFFF1F4F5),
              EgTokens.darkBgMuted,
            ),
          ),
          child: Icon(PlancheIcons.xmark, size: 18, color: PlancheColors.text2),
        ),
      ),
    );
  }
}

class const _LanguageOption({
  required final AuthLanguage language,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheTappable(
      onTap: onTap,
      selected: selected,
      minWidth: 0,
      minHeight: 64,
      fill: true,
      focusRadius: 14,
      semanticLabel: '${language.nativeName}, ${language.otherName}',
      builder: (context, pressed) => Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? PlancheColors.infoTint : PlancheColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? PlancheColors.accent
                : EgBrightness.pick(
                    const Color(0xFFD3DCDE),
                    EgTokens.darkBorderDefault,
                  ),
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          spacing: 14,
          children: [
            CountryFlag(code: language.flagCode),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    language.nativeName,
                    style: TextStyle(
                      fontSize: 15,
                      height: 20 / 15,
                      fontWeight: FontWeight.w600,
                      color: PlancheColors.text,
                    ),
                  ),
                  Text(language.otherName, style: PlancheText.t2),
                ],
              ),
            ),
            Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? PlancheColors.accentFill : null,
                border: Border.all(
                  color: selected
                      ? PlancheColors.accent
                      : const Color(0xFFB7C5CB),
                  width: 1.5,
                ),
              ),
              child: selected
                  ? const Icon(
                      PlancheIcons.checkmark,
                      size: 14,
                      color: PlancheColors.onAccent,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
