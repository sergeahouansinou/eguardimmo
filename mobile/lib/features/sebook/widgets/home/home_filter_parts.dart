import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../models/place.dart';
import '../../viewmodels/place_search_viewmodel.dart';
import 'home_style.dart';

class const FilterHairline({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      SizedBox(height: 1, child: ColoredBox(color: HomeColors.line));
}

class const FilterTextAction({
  super.key,
  required final String label,
  required final Color color,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ),
    ),
  );
}

class const FilterRow({
  super.key,
  required final String label,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 48),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      spacing: 8,
      children: [
        SizedBox(width: 114, child: FilterLabel(label)),
        Expanded(child: child),
      ],
    ),
  );
}

class const FilterLabel(final String text, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 13,
      height: 17 / 13,
      fontWeight: FontWeight.w500,
      color: HomeColors.text2,
    ),
  );
}

class const FilterInput({
  super.key,
  required final TextEditingController controller,
  required final String hint,
  required final String label,
  required final ValueChanged<String> onChanged,
  final int? maxLength,
  final bool numeric = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    textField: true,
    child: TextField(
      controller: controller,
      onChanged: onChanged,
      maxLength: maxLength,
      keyboardType: numeric ? TextInputType.number : TextInputType.text,
      inputFormatters: numeric
          ? [FilteringTextInputFormatter.digitsOnly]
          : const [],
      style: TextStyle(fontSize: 15, height: 20 / 15, color: HomeColors.text),
      decoration: InputDecoration(
        hintText: hint,
        semanticCounterText: '',
        counterText: '',
        isDense: true,
        filled: false,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
        hintStyle: TextStyle(color: HomeColors.muted),
      ),
    ),
  );
}

class const FilterPlaceTag({
  super.key,
  required final Place place,
  required final VoidCallback onClear,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Semantics(
      button: true,
      label: 'Retirer le lieu : ${place.label}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onClear,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: HomeColors.chipSelected,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: HomeColors.accent),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Flexible(
                  child: Text(
                    place.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: HomeColors.accentDark,
                    ),
                  ),
                ),
                Icon(HomeIcons.close, size: 14, color: HomeColors.accentDark),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class const FilterSuggestions({
  super.key,
  required final PlaceSearchViewModel search,
  required final ValueChanged<Place> onPick,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (search.status == PlaceSearchStatus.loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: LinearProgressIndicator(),
      );
    }
    if (search.status == PlaceSearchStatus.failed) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: GestureDetector(
          onTap: search.retry,
          child: Text(
            '${search.failure ?? 'Recherche indisponible.'} Réessayer',
            style: TextStyle(fontSize: 12, color: HomeColors.error),
          ),
        ),
      );
    }
    return Column(
      children: [
        for (final place in search.places)
          Semantics(
            button: true,
            label: place.label,
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onPick(place),
              child: SizedBox(
                height: 44,
                child: Row(
                  spacing: 8,
                  children: [
                    Icon(HomeIcons.pin, size: 16, color: HomeColors.accentDark),
                    Expanded(
                      child: Text(
                        place.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: HomeColors.text),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class const FilterPriceRow({
  super.key,
  required final TextEditingController min,
  required final TextEditingController max,
  required final bool invalid,
  required final ValueChanged<String> onMin,
  required final ValueChanged<String> onMax,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FilterLabel('Fourchette de prix (€)'),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: FilterInput(
                controller: min,
                hint: 'Min',
                label: 'Prix minimum',
                numeric: true,
                maxLength: 8,
                onChanged: onMin,
              ),
            ),
            Expanded(
              child: FilterInput(
                controller: max,
                hint: 'Max',
                label: 'Prix maximum',
                numeric: true,
                maxLength: 8,
                onChanged: onMax,
              ),
            ),
          ],
        ),
        if (invalid)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Le prix minimum doit être inférieur au prix maximum.',
              style: TextStyle(
                fontSize: 12,
                height: 16 / 12,
                color: HomeColors.error,
              ),
            ),
          ),
      ],
    ),
  );
}

class const FilterChipsRow({
  super.key,
  required final String label,
  required final List<Widget> chips,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        FilterLabel(label),
        SizedBox(
          height: 30,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: chips.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, index) => chips[index],
          ),
        ),
      ],
    ),
  );
}

class const FilterGuestsRow({
  super.key,
  required final int guests,
  required final VoidCallback onLess,
  required final VoidCallback onMore,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        const FilterLabel('Personnes (minimum)'),
        Row(
          spacing: 12,
          children: [
            FilterStepButton(
              icon: HomeIcons.minus,
              label: 'Moins de personnes',
              onTap: onLess,
            ),
            SizedBox(
              width: 60,
              child: Text(
                '$guests',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: HomeColors.text),
              ),
            ),
            FilterStepButton(
              icon: HomeIcons.plus,
              label: 'Plus de personnes',
              onTap: onMore,
            ),
          ],
        ),
      ],
    ),
  );
}

class const FilterStepButton({
  super.key,
  required final IconData icon,
  required final String label,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox.square(
        dimension: 44,
        child: Icon(icon, size: 20, color: HomeColors.accentDark),
      ),
    ),
  );
}

class const FilterApplyButton({
  super.key,
  required final String label,
  required final bool enabled,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: enabled,
    label: label,
    excludeSemantics: true,
    child: GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: enabled
              ? HomeColors.accentFill
              : EgBrightness.pick(
                  const Color(0xFFE3EAEC),
                  EgTokens.darkBgDisabled,
                ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Icon(
              HomeIcons.apply,
              size: 18,
              color: enabled
                  ? HomeColors.onAccent
                  : EgBrightness.pick(
                      const Color(0xFF7F9195),
                      EgTokens.darkTextSubtle,
                    ),
            ),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: enabled
                      ? HomeColors.onAccent
                      : EgBrightness.pick(
                          const Color(0xFF7F9195),
                          EgTokens.darkTextSubtle,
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
