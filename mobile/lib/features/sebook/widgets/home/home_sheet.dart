import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import 'home_style.dart';

/// Feuille basse de la maquette : fond blanc, coins hauts à 16, poignée de 36×5,
/// voile bleu nuit à 40 %.
Future<T?> showHomeSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  double maxHeightFactor = .92,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useRootNavigator: true,
  backgroundColor: Colors.transparent,
  barrierColor: const Color(0x6614202A),
  elevation: 0,
  constraints: BoxConstraints(
    maxHeight: MediaQuery.sizeOf(context).height * maxHeightFactor,
  ),
  builder: (context) => _SheetFrame(child: builder(context)),
);

class const _SheetFrame({required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: HomeColors.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: Stack(
          children: [
            SafeArea(top: false, child: child),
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
    );
  }
}
