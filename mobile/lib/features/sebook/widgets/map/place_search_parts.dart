import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../models/place.dart';
import '../home/home_style.dart';
import 'map_style.dart';

BorderSide get _hairline => BorderSide(color: HomeColors.line);

/// Nom sans accents ni majuscules, pour reconnaître le début saisi.
String foldText(String value) {
  const from = 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿœ';
  const to = 'aaaaaaceeeeiiiinooooouuuuyyo';
  final buffer = StringBuffer();
  for (final unit in value.toLowerCase().trim().runes) {
    final char = String.fromCharCode(unit);
    final index = from.indexOf(char);
    buffer.write(index < 0 ? char : to[index]);
  }
  return buffer.toString();
}

class const PlaceRow({
  super.key,
  required final IconData icon,
  required final Widget title,
  required final String subtitle,
  required final VoidCallback onTap,
  final bool chevron = false,
  final String? semanticLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: semanticLabel,
    excludeSemantics: semanticLabel != null,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            spacing: 12,
            children: [
              SizedBox.square(
                dimension: 36,
                child: Icon(icon, size: 20, color: HomeColors.accentDark),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    title,
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        height: 16 / 12,
                        color: HomeColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              if (chevron)
                Icon(HomeIcons.chevron, size: 14, color: HomeColors.muted),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Nom du lieu dont le début saisi est en gras : « <b>Cré</b>teil ».
class const PlaceTitle({
  super.key,
  required final Place place,
  required final String query,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final typed = query.trim();
    final matches =
        typed.isNotEmpty &&
        foldText(place.name).startsWith(foldText(typed)) &&
        typed.length <= place.name.length;
    final cut = matches ? typed.length : 0;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: place.name.substring(0, cut),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          TextSpan(
            text: place.name.substring(cut),
            style: const TextStyle(fontWeight: FontWeight.w400),
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: 14, height: 20 / 14, color: HomeColors.text),
    );
  }
}

/// Résultats : carte blanche à filets, une ligne par lieu.
class const PlaceResultList({
  super.key,
  required final List<Place> places,
  required final String query,
  required final ValueChanged<Place> onPick,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: HomeColors.card,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: HomeColors.control),
    ),
    child: Column(
      children: [
        for (var i = 0; i < places.length; i++)
          DecoratedBox(
            decoration: BoxDecoration(
              border: i == 0 ? null : Border(top: _hairline),
            ),
            child: PlaceRow(
              icon: HomeIcons.pin,
              title: PlaceTitle(place: places[i], query: query),
              subtitle: places[i].subtitle,
              chevron: true,
              semanticLabel: '${places[i].name}, ${places[i].subtitle}',
              onTap: () => onPick(places[i]),
            ),
          ),
      ],
    ),
  );
}

/// État centré : pastille ronde, titre facultatif et message.
class const PlaceEmptyState({
  super.key,
  required final IconData icon,
  required final String message,
  final String? title,
  final EdgeInsets padding = const EdgeInsets.symmetric(
    horizontal: 32,
    vertical: 40,
  ),
  final bool error = false,
  final Widget? action,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: error
                ? EgBrightness.pick(
                    const Color(0xFFFEF3F2),
                    EgTokens.darkDangerBg,
                  )
                : EgBrightness.pick(
                    const Color(0xFFF1F9FB),
                    EgTokens.darkActionSubtle,
                  ),
          ),
          child: SizedBox.square(
            dimension: 72,
            child: Icon(
              icon,
              size: 32,
              color: error ? HomeColors.error : HomeColors.accent,
            ),
          ),
        ),
        if (title != null)
          Text(
            title!,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              height: 20 / 15,
              fontWeight: FontWeight.w600,
              color: HomeColors.text,
            ),
          ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 260),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              height: 16 / 12,
              color: HomeColors.muted,
            ),
          ),
        ),
        ?action,
      ],
    ),
  );
}

/// « Villes proches » : titre suivi d'un filet, puis pastilles.
class const NearbyCities({
  super.key,
  required final List<String> names,
  required final ValueChanged<String> onPick,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
        child: LayoutBuilder(
          builder: (context, box) => Row(
            spacing: 12,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: box.maxWidth * .7),
                child: Text(
                  'Villes proches',
                  style: TextStyle(
                    fontSize: 13,
                    height: 18 / 13,
                    fontWeight: FontWeight.w600,
                    color: HomeColors.text,
                  ),
                ),
              ),
              Expanded(
                child: SizedBox(
                  height: 1,
                  child: ColoredBox(color: HomeColors.line),
                ),
              ),
            ],
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final name in names)
              _CityChip(name: name, onTap: () => onPick(name)),
          ],
        ),
      ),
    ],
  );
}

class const _CityChip({
  required final String name,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 30),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: HomeColors.card,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: HomeColors.control),
        ),
        child: Text(
          name,
          style: TextStyle(
            fontSize: 13,
            height: 20 / 13,
            fontWeight: FontWeight.w500,
            color: HomeColors.text2,
          ),
        ),
      ),
    ),
  );
}

/// Ligne d'action « Autour de moi ».
class const AroundMeRow({super.key, required final VoidCallback onTap})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlaceRow(
    icon: MapIcons.myPosition,
    title: Text(
      'Autour de moi',
      style: TextStyle(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w600,
        color: HomeColors.text,
      ),
    ),
    subtitle: 'Utiliser ma position',
    semanticLabel: 'Autour de moi, utiliser ma position',
    onTap: onTap,
  );
}
