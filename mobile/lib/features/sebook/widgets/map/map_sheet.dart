import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../home/home_style.dart';

/// Feuille modale détachée de la carte : 10 px sur les côtés, 18 px sous la
/// feuille, coins à 22, poignée de 36×5 et voile bleu nuit à 40 %.
Future<T?> showMapSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useRootNavigator: true,
  backgroundColor: Colors.transparent,
  barrierColor: const Color(0x6614202A),
  elevation: 0,
  constraints: BoxConstraints(
    maxHeight: MediaQuery.sizeOf(context).height * .92,
  ),
  builder: (context) => MapSheetFrame(child: builder(context)),
);

class const MapSheetFrame({super.key, required final Widget child})
    extends StatelessWidget {
  static const inset = 10.0;
  static const bottomGap = 18.0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      inset,
      0,
      inset,
      bottomGap + MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: HomeColors.card,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2E14202A),
            blurRadius: 28,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            Padding(padding: const EdgeInsets.only(top: 18), child: child),
            Positioned(
              top: 7,
              left: 0,
              right: 0,
              child: Center(
                child: SizedBox(
                  width: 36,
                  height: 5,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: EgBrightness.pick(
                        const Color(0xFFC4CFD1),
                        EgTokens.darkBorderToggle,
                      ),
                      borderRadius: const BorderRadius.all(Radius.circular(3)),
                    ),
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
