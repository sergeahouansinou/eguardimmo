import 'package:flutter/material.dart';

import '../../../kit/kit_buttons.dart';
import '../../../kit/kit_style.dart';

/// État vide centré (.emp) de l'écran d'attestation : pastille, titre, message
/// et action facultative.
class const AttestationNotice({
  super.key,
  required final IconData icon,
  required final String title,
  required final String message,
  final String? actionLabel,
  final VoidCallback? onAction,
  final bool busy = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
      child: Semantics(
        container: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: KitColors.nightTint,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: KitColors.night),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                height: 20 / 14,
                fontWeight: FontWeight.w600,
                color: KitColors.text,
              ),
            ),
            Text(message, textAlign: TextAlign.center, style: KitText.sub),
            if (actionLabel != null) ...[
              const SizedBox(height: 10),
              KitButton(label: actionLabel!, onPressed: onAction, busy: busy),
            ],
          ],
        ),
      ),
    );
  }
}
