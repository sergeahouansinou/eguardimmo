import 'package:flutter/material.dart';

import 'brightness.dart';

/// Aligne [EgBrightness] sur le thème ; les widgets `const` ne dépendant pas
/// du thème, tous les descendants sont marqués à reconstruire à la bascule.
class const EgBrightnessSync({super.key, required final Widget child})
    extends StatefulWidget {
  @override
  State<EgBrightnessSync> createState() => _EgBrightnessSyncState();
}

class _EgBrightnessSyncState() extends State<EgBrightnessSync> {
  static int _mounted = 0;

  @override
  void initState() {
    super.initState();
    _mounted++;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final brightness = Theme.of(context).brightness;
    if (brightness == EgBrightness.current) return;
    EgBrightness.current = brightness;
    // visitChildElements est interdit pendant le build : passer par Element.
    (context as Element).visitChildren(_markNeedsBuild);
  }

  static void _markNeedsBuild(Element element) {
    element.markNeedsBuild();
    // Des peintres lisent les jetons et refusent de repeindre seuls.
    if (element is RenderObjectElement) element.renderObject.markNeedsPaint();
    element.visitChildren(_markNeedsBuild);
  }

  @override
  void dispose() {
    if (--_mounted == 0) EgBrightness.current = Brightness.light;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
