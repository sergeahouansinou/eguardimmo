import 'package:flutter/material.dart';

import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';
import '../models/auth_country.dart';
import '../models/auth_language.dart';
import 'auth_style.dart';

Future<AuthCountry?> showCountrySheet(
  BuildContext context, {
  required AuthCountry selected,
}) => _showSheet<AuthCountry>(
  context,
  (sheetContext) => _CountrySheet(selected: selected),
);

Future<AuthLanguage?> showLanguageSheet(
  BuildContext context, {
  required AuthLanguage selected,
}) => _showSheet<AuthLanguage>(
  context,
  (sheetContext) => _LanguageSheet(selected: selected),
);

Future<T?> _showSheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: AuthColors.scrim,
      elevation: 0,
      builder: builder,
    );

class const _SheetFrame({
  required final String title,
  required final List<Widget> children,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AuthColors.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 18, bottom: 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 8, 8),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 24,
                            height: 24,
                            child: Icon(
                              AuthIcons.globe,
                              size: 20,
                              color: AuthColors.accentDark,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Semantics(
                              header: true,
                              child: Text(title, style: AuthText.sheetTitle),
                            ),
                          ),
                          Semantics(
                            button: true,
                            label: 'Fermer',
                            excludeSemantics: true,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => Navigator.of(context).pop(),
                              child: SizedBox(
                                width: 40,
                                height: 40,
                                child: Center(
                                  child: Icon(
                                    AuthIcons.close,
                                    size: 20,
                                    color: AuthColors.text2,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    ...children,
                  ],
                ),
              ),
              Positioned(
                top: 7,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    width: 36,
                    height: 5,
                    decoration: BoxDecoration(
                      color: EgBrightness.pick(
                        const Color(0xFFC4CFD1),
                        EgTokens.darkBorderToggle,
                      ),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _CountrySheet({required final AuthCountry selected})
    extends StatefulWidget {
  @override
  State<_CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState() extends State<_CountrySheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final needle = _query.trim().toLowerCase();
    final countries = AuthCountries.prioritized
        .where(
          (country) =>
              needle.isEmpty || country.name.toLowerCase().contains(needle),
        )
        .toList();
    return _SheetFrame(
      title: 'Veuillez choisir votre pays',
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: _SearchField(
            onChanged: (value) => setState(() => _query = value),
          ),
        ),
        const _Rule(),
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 420),
            child: countries.isEmpty
                ? const _EmptyResult()
                : ListView.separated(
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    itemCount: countries.length,
                    separatorBuilder: (context, index) => const _Rule(),
                    itemBuilder: (context, index) {
                      final country = countries[index];
                      final on = country.code == widget.selected.code;
                      return _Option(
                        selected: on,
                        onTap: () => Navigator.of(context).pop(country),
                        child: Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: on
                                    ? AuthColors.accentFill
                                    : AuthColors.surface,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                country.code,
                                style: AuthText.code.copyWith(
                                  color: on ? Colors.white : null,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    country.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: AuthText.optionName,
                                  ),
                                  Text(
                                    country.dialCode,
                                    style: AuthText.optionSub,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              height: 20,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: const Color(0x1A1A6F84),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                country.currency,
                                style: AuthText.currency,
                              ),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              width: 16,
                              child: Icon(
                                on ? AuthIcons.checkCircle : AuthIcons.chevron,
                                size: 16,
                                color: on
                                    ? AuthColors.accent
                                    : AuthColors.muted,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class const _LanguageSheet({required final AuthLanguage selected})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => _SheetFrame(
    title: 'Langage',
    children: [
      const _Rule(),
      for (final language in AuthLanguage.values) ...[
        if (language != AuthLanguage.values.first) const _Rule(),
        _Option(
          selected: language == selected,
          onTap: () => Navigator.of(context).pop(language),
          child: Row(
            children: [
              _Flag(language: language, selected: language == selected),
              const SizedBox(width: 12),
              Expanded(
                child: Text(language.label, style: AuthText.optionLanguage),
              ),
              Icon(
                language == selected ? AuthIcons.checkCircle : AuthIcons.ring,
                size: 22,
                color: language == selected
                    ? AuthColors.accent
                    : AuthColors.muted,
              ),
            ],
          ),
        ),
      ],
    ],
  );
}

class const _Flag({
  required final AuthLanguage language,
  required final bool selected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 22,
    height: 15,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(2),
      boxShadow: selected
          ? [BoxShadow(color: AuthColors.accent, spreadRadius: 1.5)]
          : null,
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: ColoredBox(
        color: language == AuthLanguage.fr
            ? Colors.transparent
            : AuthColors.surface,
        child: Image.asset(
          language == AuthLanguage.fr
              ? 'assets/img/auth/flag_fr.png'
              : 'assets/img/auth/flag_en.png',
          fit: BoxFit.fill,
          excludeFromSemantics: true,
        ),
      ),
    ),
  );
}

class const _Option({
  required final Widget child,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Align(alignment: Alignment.centerLeft, child: child),
        ),
      ),
    ),
  );
}

class const _Rule() extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      SizedBox(height: 1, child: ColoredBox(color: AuthColors.line));
}

class const _SearchField({required final ValueChanged<String> onChanged})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    height: 40,
    padding: const EdgeInsets.symmetric(horizontal: 12),
    decoration: BoxDecoration(
      color: AuthColors.card,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AuthColors.control),
    ),
    child: Row(
      children: [
        Icon(AuthIcons.search, size: 18, color: AuthColors.muted),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            onChanged: onChanged,
            style: AuthText.input,
            cursorColor: AuthColors.accent,
            decoration: InputDecoration(
              isCollapsed: true,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              hintText: 'Rechercher un pays…',
              hintStyle: AuthText.placeholder.copyWith(color: AuthColors.muted),
            ),
          ),
        ),
      ],
    ),
  );
}

class const _EmptyResult() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Aucun pays trouvé',
          style: AuthText.optionName.copyWith(fontSize: 15),
        ),
        const SizedBox(height: 6),
        Text('Modifiez votre recherche.', style: AuthText.sub),
      ],
    ),
  );
}
