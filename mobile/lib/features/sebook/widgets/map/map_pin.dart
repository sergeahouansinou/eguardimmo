import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../models/listing_enums.dart';
import '../../models/listing_map_pin.dart';
import '../home/home_style.dart';
import '../home/listing_placeholder.dart';
import 'map_style.dart';

/// Épingle de la carte : pastille de maison à gauche, prix en pilule teal et
/// petite pointe. Le texte ne suit pas l'échelle du système : c'est un repère
/// graphique de hauteur fixe, le libellé complet reste lu par le lecteur
/// d'écran.
class const MapPinView({
  super.key,
  required final ListingMapPin pin,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  static const _thumb = 22.0;
  static const _gap = 5.0;
  static const _left = 3.0;
  static const _right = 9.0;
  static const _text = TextStyle(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w700,
    color: HomeColors.onAccent,
  );

  static String priceLabel(ListingMapPin pin) {
    final listing = pin.listing;
    final amount = Formatters.moneyCompact(
      listing.price.minor,
      currency: listing.price.currency,
    );
    return listing.priceUnit == PriceUnit.night ? '$amount/nuit' : amount;
  }

  /// Largeur de la zone tactile : pilule, plus la marge de toucher latérale.
  static double markerWidth(String label) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: _text),
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.noScaling,
    )..layout();
    final width = _left + _thumb + _gap + painter.width + _right;
    painter.dispose();
    return width + 2 * 4;
  }

  static const markerHeight = MapLayout.pinHeight + 2 * MapLayout.pinHitPadding;

  @override
  Widget build(BuildContext context) {
    final label = priceLabel(pin);
    return MediaQuery.withNoTextScaling(
      child: Semantics(
        button: true,
        selected: selected,
        label: 'Bien à $label',
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 4,
              vertical: MapLayout.pinHitPadding,
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  height: MapLayout.pinHeight,
                  padding: const EdgeInsets.only(left: _left, right: _right),
                  decoration: BoxDecoration(
                    color: HomeColors.accentFill,
                    borderRadius: BorderRadius.circular(
                      MapLayout.pinHeight / 2,
                    ),
                    boxShadow: [
                      if (selected)
                        const BoxShadow(
                          color: HomeColors.onAccent,
                          spreadRadius: 2,
                        ),
                      BoxShadow(
                        color: selected
                            ? const Color(0x4D14202A)
                            : MapColors.shadow,
                        blurRadius: selected ? 8 : 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: _gap,
                    children: [
                      const _Thumb(),
                      Text(label, maxLines: 1, style: _text),
                    ],
                  ),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: -MapLayout.pinTip,
                  child: Center(
                    child: CustomPaint(
                      size: Size(8, MapLayout.pinTip),
                      painter: _TipPainter(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const _Thumb() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: MapPinView._thumb,
    height: MapPinView._thumb,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: HomeColors.card,
      border: Border.fromBorderSide(
        BorderSide(color: HomeColors.onAccent, width: 1.5),
      ),
    ),
    child: const ListingPlaceholder(plain: true),
  );
}

class const _TipPainter() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final tip = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(tip, Paint()..color = HomeColors.accentFill);
  }

  @override
  bool shouldRepaint(_TipPainter oldDelegate) => false;
}
