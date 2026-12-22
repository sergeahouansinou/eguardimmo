import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../home/home_category_chips.dart';
import '../home/home_filter_parts.dart';
import '../home/home_style.dart';

const _fieldBorder = Border.fromBorderSide(
  BorderSide(color: HomeColors.control),
);

/// Bloc blanc à filets de la feuille : filtres rangés en lignes séparées.
class const MapFilterGroup({super.key, required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: HomeColors.white,
      borderRadius: BorderRadius.circular(14),
      border: _fieldBorder,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const FilterHairline(),
          children[i],
        ],
      ],
    ),
  );
}

/// Étiquette puis pastilles défilantes jusqu'aux bords du bloc.
class const MapChipsField({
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
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: FilterLabel(label),
        ),
        SizedBox(
          height: 30,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: chips.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, index) => chips[index],
          ),
        ),
      ],
    ),
  );
}

class const MapChoiceChip({
  super.key,
  required final String label,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      HomeChoiceChip(label: label, selected: selected, onTap: onTap);
}

/// « Fourchette de prix (€) » : deux champs sans cadre, consigne et erreur
/// sur toute la largeur.
class const MapPriceField({
  super.key,
  required final TextEditingController min,
  required final TextEditingController max,
  required final bool invalid,
  required final ValueChanged<String> onMin,
  required final ValueChanged<String> onMax,
}) extends StatelessWidget {
  static const invalidMessage =
      'Le prix minimum doit être inférieur au prix maximum.';

  @override
  Widget build(BuildContext context) {
    final stacked =
        MediaQuery.textScalerOf(context).scale(13) > 17 ||
        MediaQuery.sizeOf(context).width < 340;
    final inputs = Row(
      spacing: 8,
      children: [
        Expanded(
          child: _PriceInput(
            controller: min,
            hint: 'Min',
            label: 'Prix minimum',
            invalid: invalid,
            onChanged: onMin,
          ),
        ),
        Expanded(
          child: _PriceInput(
            controller: max,
            hint: 'Max',
            label: 'Prix maximum',
            invalid: invalid,
            onChanged: onMax,
          ),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (stacked) ...[
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: FilterLabel('Fourchette de prix (€)'),
            ),
            inputs,
          ] else
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                spacing: 8,
                children: [
                  const SizedBox(
                    width: 122,
                    child: FilterLabel('Fourchette de prix (€)'),
                  ),
                  Expanded(child: inputs),
                ],
              ),
            ),
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              'Par mois en longue durée, par nuit en courte durée.',
              style: TextStyle(
                fontSize: 11,
                height: 14 / 11,
                color: HomeColors.muted,
              ),
            ),
          ),
          if (invalid)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                invalidMessage,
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
}

class const _PriceInput({
  required final TextEditingController controller,
  required final String hint,
  required final String label,
  required final bool invalid,
  required final ValueChanged<String> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const none = InputBorder.none;
    final error = UnderlineInputBorder(
      borderSide: BorderSide(
        color: invalid ? HomeColors.error : HomeColors.accent,
        width: 2,
      ),
    );
    return Semantics(
      label: label,
      textField: true,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        maxLength: 8,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: const TextStyle(
          fontSize: 15,
          height: 20 / 15,
          color: HomeColors.text,
        ),
        decoration: InputDecoration(
          hintText: hint,
          counterText: '',
          semanticCounterText: '',
          isDense: true,
          filled: false,
          border: none,
          enabledBorder: invalid ? error : none,
          focusedBorder: error,
          contentPadding: const EdgeInsets.symmetric(vertical: 13),
          hintStyle: const TextStyle(color: HomeColors.muted),
        ),
      ),
    );
  }
}

/// « Voyageurs minimum » : libellé à gauche, pas à pas à droite.
class const MapGuestsRow({
  super.key,
  required final int guests,
  required final VoidCallback onLess,
  required final VoidCallback onMore,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    spacing: 8,
    children: [
      const Flexible(
        child: Text(
          'Voyageurs minimum',
          style: TextStyle(
            fontSize: 13,
            height: 16 / 13,
            fontWeight: FontWeight.w500,
            color: HomeColors.text2,
          ),
        ),
      ),
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          _Step(
            icon: HomeIcons.minus,
            label: 'Moins de voyageurs',
            onTap: onLess,
          ),
          SizedBox(
            width: 32,
            child: Text(
              '$guests',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                height: 20 / 14,
                fontWeight: FontWeight.w700,
                color: HomeColors.text,
              ),
            ),
          ),
          _Step(
            icon: HomeIcons.plus,
            label: 'Plus de voyageurs',
            onTap: onMore,
          ),
        ],
      ),
    ],
  );
}

class const _Step({
  required final IconData icon,
  required final String label,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: HomeColors.white,
            borderRadius: BorderRadius.circular(10),
            border: _fieldBorder,
          ),
          child: Icon(icon, size: 16, color: HomeColors.accentDark),
        ),
      ),
    ),
  );
}
