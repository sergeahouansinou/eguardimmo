import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../stock/widgets/stock_undo_note.dart';
import '../../ui/ag_form.dart';
import '../../ui/ag_glyph.dart';
import '../../ui/ag_header_actions.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_style.dart';
import '../../units/widgets/ag_notice.dart';
import '../viewmodels/place_form_controller.dart';
import 'place_map.dart';

class const PlaceHeaderAction({
  super.key,
  required final String label,
  required final IconData icon,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxWidth: MediaQuery.sizeOf(context).width * .42,
    ),
    child: AgTextAction(label: label, icon: icon, onPressed: onPressed),
  );
}

class const PlaceMapThumb({
  super.key,
  required final String caption,
  required final String semanticLabel,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: semanticLabel,
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AgLayout.radius),
          border: Border.all(color: AgColors.control),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AgLayout.radius - 1),
          child: SizedBox(
            height: 112,
            child: PlaceMapCanvas(
              layout: PlaceMapLayout.thumb,
              pin: const Offset(.5, .48),
              overlays: [
                Positioned(
                  left: 8,
                  bottom: 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AgColors.white,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x3314202A),
                          offset: Offset(0, 2),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 30),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 6,
                          children: [
                            const AgGlyph(
                              AgGlyphs.map,
                              size: 14,
                              color: AgColors.accentDark,
                            ),
                            Text(
                              caption,
                              style: AgText.of(
                                12,
                                16,
                                weight: FontWeight.w600,
                                color: AgColors.accentDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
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

class const PlaceQuickFill({
  super.key,
  required final PlaceFormController controller,
  final bool withLocation = true,
}) extends StatelessWidget {
  Future<void> _paste(BuildContext context) async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!context.mounted) return;
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty || !controller.paste(text)) {
      showAgNotice(
        context,
        'Aucune adresse reconnue dans le presse-papiers',
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      AgQuickActions(
        actions: [
          if (withLocation)
            AgQuickAction(
              label: 'Ma position',
              icon: AgIcons.locate,
              onPressed: () => showAgNotice(
                context,
                'Position indisponible : saisissez l’adresse ou piquez-la sur la carte.',
                error: true,
              ),
            ),
          AgQuickAction(
            label: 'Coller',
            icon: AgIcons.paste,
            onPressed: () => _paste(context),
          ),
          AgQuickAction(
            label: 'Dicter',
            icon: AgIcons.mic,
            onPressed: () => showAgNotice(
              context,
              'Touchez le micro du clavier pour dicter l’adresse.',
            ),
          ),
        ],
      ),
      if (controller.quickMessage case final message?)
        StockUndoNote(message: message, onUndo: controller.undo),
    ],
  );
}
