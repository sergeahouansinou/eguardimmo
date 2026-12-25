import 'package:flutter/material.dart';

import '../models/social_credential.dart';
import 'auth_blocks.dart';
import 'auth_style.dart';

class const SocialButtons({
  super.key,
  required final String verb,
  final bool showVerb = true,
  required final bool Function(SocialProvider) isAvailable,
  required final bool busy,
  required final void Function(SocialProvider) onPressed,
}) extends StatefulWidget {
  @override
  State<SocialButtons> createState() => _SocialButtonsState();
}

class _SocialButtonsState() extends State<SocialButtons> {
  SocialProvider? _unavailable;

  void _tap(SocialProvider provider) {
    if (!widget.isAvailable(provider)) {
      setState(() => _unavailable = provider);
      return;
    }
    setState(() => _unavailable = null);
    widget.onPressed(provider);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AuthOrDivider(),
        const SizedBox(height: 12),
        for (final provider in SocialProvider.values) ...[
          if (provider != SocialProvider.values.first)
            const SizedBox(height: 8),
          _SocialButton(
            label: '${widget.verb} ${provider.label}',
            text: widget.showVerb ? null : provider.label,
            asset: provider == SocialProvider.google
                ? 'assets/img/auth/google.png'
                : 'assets/img/auth/apple.png',
            onPressed: widget.busy ? null : () => _tap(provider),
          ),
        ],
        if (_unavailable != null) ...[
          const SizedBox(height: 12),
          AuthAlert(
            tone: AuthAlertTone.warning,
            message:
                'La connexion avec ${_unavailable!.label} n’est pas disponible sur cet appareil pour le moment.',
          ),
        ],
      ],
    );
  }
}

class const _SocialButton({
  required final String label,
  final String? text,
  required final String asset,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onPressed != null,
    label: label,
    excludeSemantics: true,
    child: Opacity(
      opacity: onPressed == null ? 0.45 : 1,
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: Color(0xFFD3DCDE)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(asset, width: 18, height: 18),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    text ?? label,
                    textAlign: TextAlign.center,
                    // Bouton clair dans les deux thèmes (chartes Google et Apple).
                    style: AuthText.social.copyWith(
                      color: const Color(0xFF14202A),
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
