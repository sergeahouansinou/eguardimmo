import 'package:flutter/material.dart';

import 'auth_style.dart';

class const AuthFieldLabel(final String text, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: text,
      style: AuthText.label,
      children: [
        TextSpan(
          text: ' *',
          style: TextStyle(color: AuthColors.error),
        ),
      ],
    ),
  );
}

class const AuthFieldError(final String message, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(AuthIcons.alert, size: 13, color: AuthColors.error),
          ),
          const SizedBox(width: 4),
          Expanded(child: Text(message, style: AuthText.error)),
        ],
      ),
    ),
  );
}

enum AuthAlertTone() {
  error,
  warning,
  success,
  info,
}

class const AuthAlert({
  super.key,
  required final String message,
  final AuthAlertTone tone = AuthAlertTone.error,
  final IconData? icon,
  final String? linkLabel,
  final VoidCallback? onLink,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final (background, border, color, glyph) = switch (tone) {
      AuthAlertTone.error => (
        AuthColors.errorTint,
        Colors.transparent,
        AuthColors.error,
        AuthIcons.alert,
      ),
      AuthAlertTone.warning => (
        AuthColors.warnBackground,
        AuthColors.warnBorder,
        AuthColors.warnText,
        AuthIcons.warning,
      ),
      AuthAlertTone.success => (
        AuthColors.accentTint,
        AuthColors.accentBorder,
        AuthColors.accentDark,
        AuthIcons.checkCircle,
      ),
      AuthAlertTone.info => (
        AuthColors.accentTint,
        AuthColors.infoBorder,
        AuthColors.accentDark,
        AuthIcons.info,
      ),
    };
    final style = AuthText.alert.copyWith(color: color);
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon ?? glyph, size: 16, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: message,
                  style: style,
                  children: [
                    if (linkLabel != null) ...[
                      const TextSpan(text: ' '),
                      WidgetSpan(
                        alignment: PlaceholderAlignment.baseline,
                        baseline: TextBaseline.alphabetic,
                        child: GestureDetector(
                          onTap: onLink,
                          child: Text(
                            linkLabel!,
                            style: style.copyWith(
                              fontWeight: FontWeight.w700,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const AuthOrDivider({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 20,
    child: Row(
      children: [
        Expanded(
          child: ColoredBox(
            color: AuthColors.rule,
            child: const SizedBox(height: 1),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text('OU', style: AuthText.or),
        ),
        Expanded(
          child: ColoredBox(
            color: AuthColors.rule,
            child: const SizedBox(height: 1),
          ),
        ),
      ],
    ),
  );
}

class const AuthNote({
  super.key,
  required final String text,
  final bool centered = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: centered
        ? MainAxisAlignment.center
        : MainAxisAlignment.start,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(AuthIcons.clock, size: 14, color: AuthColors.muted),
      const SizedBox(width: 6),
      Flexible(child: Text(text, style: AuthText.note)),
    ],
  );
}

class const AuthCenteredHeader({
  super.key,
  required final IconData icon,
  required final String title,
  required final List<Widget> lines,
  final bool warning = false,
  final double topPadding = 0,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: topPadding),
    child: Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: warning ? AuthColors.warnBackground : AuthColors.accentFaint,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 32,
            color: warning ? AuthColors.warnText : AuthColors.accent,
          ),
        ),
        const SizedBox(height: 6),
        Semantics(
          header: true,
          child: Text(title, textAlign: TextAlign.center, style: AuthText.h1),
        ),
        for (final line in lines) ...[const SizedBox(height: 6), line],
      ],
    ),
  );
}

class const AuthSubText(final String text, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Text(text, textAlign: TextAlign.center, style: AuthText.sub);
}

class const AuthMail(final String email, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Text(email, textAlign: TextAlign.center, style: AuthText.mail);
}

class const AuthTitleBlock({
  super.key,
  required final String title,
  required final String subtitle,
  final bool big = false,
  final double gap = 4,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Semantics(
        header: true,
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: big ? AuthText.big26 : AuthText.h1,
        ),
      ),
      SizedBox(height: gap),
      Text(
        subtitle,
        textAlign: TextAlign.center,
        style: big ? AuthText.sub13 : AuthText.sub,
      ),
    ],
  );
}

class const AuthToast(final String message, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AuthColors.inkFill,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x4714202A),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(AuthIcons.toastCheck, size: 20, color: Colors.white),
          const SizedBox(width: 8),
          Expanded(child: Text(message, style: AuthText.toast)),
        ],
      ),
    ),
  );
}
