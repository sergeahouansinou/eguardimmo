import 'package:flutter/material.dart';

import 'planche_field_group.dart';
import 'planche_style.dart';

/// Cadre commun des champs : libellé (astérisque rouge si requis), zone de
/// saisie, erreur ou aide. Seul, c'est `.fld` (libellé au-dessus, boîte de
/// 44 px) ; dans un [PlancheFieldGroup], une ligne libellé / valeur.
class const PlancheFieldFrame({
  super.key,
  required final String label,
  required final Widget input,
  final bool isRequired = false,
  final bool focused = false,
  final String? error,
  final String? helper,
  final bool multiline = false,
  final IconData? icon,
  final Widget? trailing,
  final VoidCallback? onTap,
}) extends StatelessWidget {
  Widget _label(TextStyle style) => Text.rich(
    TextSpan(
      text: label,
      style: style,
      children: [
        if (isRequired)
          const TextSpan(
            text: '\u00a0*',
            style: TextStyle(color: PlancheColors.error),
          ),
      ],
    ),
    semanticsLabel: isRequired ? '$label, obligatoire' : label,
  );

  Widget? _message() {
    final problem = error;
    final hint = helper;
    if (problem != null) {
      return Semantics(
        liveRegion: true,
        child: Text(problem, style: PlancheText.error),
      );
    }
    if (hint != null) return Text(hint, style: PlancheText.t2);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final message = _message();
    final invalid = error != null;
    final glyph = icon;
    final tail = trailing;
    final inGroup = PlancheFieldGroup.contains(context);
    final stacked =
        multiline || MediaQuery.textScalerOf(context).scale(1) > 1.3;

    if (inGroup) {
      final edge = invalid
          ? PlancheColors.error
          : (focused ? PlancheColors.accent : null);
      Widget area = Container(
        constraints: BoxConstraints(minHeight: multiline ? 64 : 46),
        padding: EdgeInsets.symmetric(vertical: multiline ? 2 : 0),
        alignment: multiline ? Alignment.topLeft : Alignment.centerLeft,
        foregroundDecoration: edge == null
            ? null
            : BoxDecoration(
                border: Border(bottom: BorderSide(color: edge, width: 2)),
              ),
        child: Row(
          children: [
            Expanded(child: input),
            ?tail,
          ],
        ),
      );
      if (onTap != null) {
        area = GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: area,
        );
      }
      return Padding(
        padding: EdgeInsets.only(
          top: stacked ? 10 : 4,
          bottom: stacked ? 10 : 4,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            if (stacked) ...[
              _label(PlancheText.groupedLabel),
              area,
            ] else
              Row(
                spacing: 8,
                children: [
                  SizedBox(width: 122, child: _label(PlancheText.groupedLabel)),
                  Expanded(child: area),
                ],
              ),
            if (message != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: message,
              ),
          ],
        ),
      );
    }

    Widget box = Container(
      constraints: BoxConstraints(minHeight: multiline ? 96 : 44),
      padding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: multiline ? 10 : 0,
      ),
      alignment: multiline ? Alignment.topLeft : Alignment.centerLeft,
      decoration: BoxDecoration(
        color: PlancheColors.white,
        borderRadius: BorderRadius.circular(PlancheLayout.fieldRadius),
        border: Border.all(
          color: invalid
              ? PlancheColors.error
              : (focused ? PlancheColors.accent : PlancheColors.box),
        ),
      ),
      child: Row(
        spacing: 8,
        crossAxisAlignment: multiline
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          if (glyph != null)
            ExcludeSemantics(
              child: Icon(glyph, size: 18, color: PlancheColors.muted),
            ),
          Expanded(child: input),
          ?tail,
        ],
      ),
    );
    if (onTap != null) {
      box = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: box,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [_label(PlancheText.label), box, ?message],
    );
  }
}
