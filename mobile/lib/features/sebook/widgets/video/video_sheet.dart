import 'package:flutter/material.dart';

import 'video_style.dart';

/// Feuille sombre détachée de la maquette 28 : 10 px sur les côtés, 18 px en
/// bas, coins à 22, poignée de 36×5, voile bleu nuit à 40 %.
Future<T?> showVideoSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useRootNavigator: true,
  backgroundColor: Colors.transparent,
  barrierColor: VideoColors.scrim,
  elevation: 0,
  builder: (context) => VideoSheetFrame(child: builder(context)),
);

class const VideoSheetFrame({super.key, required final Widget child})
    extends StatelessWidget {
  static const _side = 10.0;
  static const _bottom = 18.0;
  static const _keyboardGap = 10.0;

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        _side,
        0,
        _side,
        keyboard > 0 ? keyboard + _keyboardGap : _bottom,
      ),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: VideoColors.sheet,
          borderRadius: BorderRadius.all(Radius.circular(22)),
          boxShadow: [
            BoxShadow(
              color: Color(0x2E14202A),
              blurRadius: 28,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(22)),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 18, bottom: 16),
                child: DefaultTextStyle.merge(
                  style: const TextStyle(color: VideoColors.white),
                  child: child,
                ),
              ),
              const Positioned(
                top: 7,
                left: 0,
                right: 0,
                child: ExcludeSemantics(
                  child: Center(
                    child: SizedBox(
                      width: 36,
                      height: 5,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Color(0xFFC4CFD1),
                          borderRadius: BorderRadius.all(Radius.circular(3)),
                        ),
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
}
