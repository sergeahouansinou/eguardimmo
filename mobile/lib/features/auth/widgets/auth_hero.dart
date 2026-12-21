import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'auth_style.dart';

class const AuthHero({
  super.key,
  required final VoidCallback? onBack,
  final bool large = true,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final height = large ? 208.0 : 132.0;
    final logoBox = large ? 96.0 : 64.0;
    final logoWidth = large ? 62.0 : 40.0;
    final logoHeight = large ? 66.0 : 43.0;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: AuthColors.heroBase),
            ExcludeSemantics(
              child: Image.asset(
                large
                    ? 'assets/img/auth/hero_welcome.jpg'
                    : 'assets/img/auth/hero_login.jpg',
                fit: BoxFit.cover,
                alignment: Alignment(0, large ? 0.16 : -0.2),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x800B2E38),
                    Color(0x140B2E38),
                    Color(0x4D0B2E38),
                  ],
                  stops: [0, 0.55, 1],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: large ? 14 : 10,
              child: Center(
                child: Semantics(
                  label: 'eGuardImmo',
                  image: true,
                  child: SizedBox(
                    width: logoBox,
                    height: logoBox,
                    child: Center(
                      child: Image.asset(
                        'assets/img/auth/logo.png',
                        width: logoWidth,
                        height: logoHeight,
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (onBack != null)
              Positioned(
                left: 10,
                top: (top - 14).clamp(48.0, 80.0),
                child: Semantics(
                  button: true,
                  label: 'Retour',
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: onBack,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: Color(0x730B2E38),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        AuthIcons.back,
                        size: 20,
                        color: Colors.white,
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

class const AuthLogoMark({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'eGuardImmo',
      image: true,
      child: SizedBox(
        width: 96,
        height: 96,
        child: Center(
          child: Image.asset(
            'assets/img/auth/logo.png',
            width: 62,
            height: 66,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
  }
}
