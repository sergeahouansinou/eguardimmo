import 'package:flutter/material.dart';

import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/dashed_frame.dart';
import '../../../core/widgets/planche/planche.dart';

/// Cadre `.pad` de 150 px : vide, pointillé et invitant ; signé, plein, avec
/// le nom en écriture penchée, un trait et la légende « nom · date ». Le nom
/// est celui du compte, que le serveur reprendra : rien n'est saisi ici.
class const SignaturePad({
  super.key,
  required final bool signed,
  required final String name,
  required final String dateLabel,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  static const height = 150.0;
  static Color get _ink =>
      EgBrightness.pick(const Color(0xFF0B2E38), EgTokens.darkTextDefault);

  @override
  Widget build(BuildContext context) {
    final content = SizedBox(
      height: height,
      child: signed
          ? _Signed(name: name, dateLabel: dateLabel)
          : const _Empty(),
    );
    return Semantics(
      button: true,
      label: signed
          ? 'Zone de signature : signé par $name'
          : 'Zone de signature : touchez pour signer',
      excludeSemantics: true,
      onTap: onTap,
      child: PlancheTappable(
        onTap: onTap,
        minHeight: height,
        fill: true,
        focusRadius: 12,
        builder: (context, pressed) => signed
            ? DecoratedBox(
                decoration: BoxDecoration(
                  color: PlancheColors.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: PlancheColors.accent, width: 1.5),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: content,
                ),
              )
            : DashedFrame(
                color: PlancheColors.accent,
                radius: 12,
                strokeWidth: 1.5,
                dash: 5,
                gap: 4,
                fill: pressed ? PlancheColors.pressed : null,
                child: content,
              ),
      ),
    );
  }
}

class const _Empty() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 6,
      children: [
        ExcludeSemantics(
          child: Icon(
            PlancheIcons.signature,
            size: 30,
            color: PlancheColors.accent,
          ),
        ),
        Text(
          'Touchez ici pour signer',
          style: PlancheText.t2.copyWith(fontSize: 13, height: 18 / 13),
        ),
      ],
    );
  }
}

class const _Signed({
  required final String name,
  required final String dateLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 34,
          child: Transform.rotate(
            angle: -4 * 3.1415926535 / 180,
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 38,
                height: 44 / 38,
                fontWeight: FontWeight.w500,
                letterSpacing: -.5,
                color: SignaturePad._ink,
              ),
            ),
          ),
        ),
        Positioned(
          left: 62,
          right: 50,
          bottom: 34,
          height: 14,
          child: Transform.rotate(
            angle: -2 * 3.1415926535 / 180,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: SignaturePad._ink, width: 2.5),
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.elliptical(40, 14),
                  bottomRight: Radius.elliptical(60, 14),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 18,
          right: 18,
          bottom: 30,
          height: 1,
          child: ColoredBox(color: PlancheColors.line),
        ),
        Positioned(
          left: 18,
          right: 18,
          bottom: 8,
          child: Text(
            '$name · $dateLabel',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: PlancheText.t3,
          ),
        ),
      ],
    );
  }
}
