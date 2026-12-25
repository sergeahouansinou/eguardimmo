import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../models/registration_profile.dart';
import 'auth_blocks.dart';
import 'auth_style.dart';

IconData _profileIcon(RegistrationProfile profile) => switch (profile) {
  RegistrationProfile.individualLandlord => AuthIcons.house,
  RegistrationProfile.agency => AuthIcons.building,
  RegistrationProfile.traveler => AuthIcons.plane,
  RegistrationProfile.tenant => AuthIcons.person,
};

class const ProfilePicker({
  super.key,
  required final RegistrationProfile selected,
  required final ValueChanged<RegistrationProfile> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const profiles = RegistrationProfile.values;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AuthFieldLabel('Je suis'),
        const SizedBox(height: 4),
        Container(
          decoration: BoxDecoration(
            color: AuthColors.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AuthColors.control),
          ),
          child: Column(
            children: [
              for (var row = 0; row < 2; row++) ...[
                if (row > 0) const SizedBox(height: 8),
                Row(
                  children: [
                    for (var col = 0; col < 2; col++) ...[
                      if (col > 0) const SizedBox(width: 8),
                      Expanded(
                        child: _ProfileCell(
                          profile: profiles[row * 2 + col],
                          selected: selected == profiles[row * 2 + col],
                          onTap: () => onChanged(profiles[row * 2 + col]),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class const _ProfileCell({
  required final RegistrationProfile profile,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    excludeSemantics: true,
    label: '${profile.label}, ${profile.hint}',
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: selected ? const Color(0x121A6F84) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AuthColors.accent : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: Center(
                child: Icon(
                  _profileIcon(profile),
                  size: 20,
                  color: AuthColors.accentDark,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AuthText.profile.copyWith(
                      color: selected
                          ? AuthColors.accentDark
                          : AuthColors.text2,
                    ),
                  ),
                  Text(
                    profile.hint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AuthText.profileHint,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class const TermsRow({
  super.key,
  required final bool accepted,
  required final String? errorText,
  required final ValueChanged<bool> onChanged,
  required final VoidCallback onTerms,
  required final VoidCallback onPrivacy,
}) extends StatefulWidget {
  @override
  State<TermsRow> createState() => _TermsRowState();
}

class _TermsRowState() extends State<TermsRow> {
  late final TapGestureRecognizer _terms = TapGestureRecognizer()
    ..onTap = () => widget.onTerms();
  late final TapGestureRecognizer _privacy = TapGestureRecognizer()
    ..onTap = () => widget.onPrivacy();

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 32,
              height: 32,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: -12,
                    top: -12,
                    child: Semantics(
                      checked: widget.accepted,
                      inMutuallyExclusiveGroup: false,
                      label: 'Accepter les conditions d’utilisation',
                      excludeSemantics: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => widget.onChanged(!widget.accepted),
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Center(
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: widget.accepted
                                    ? AuthColors.accentFill
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: widget.accepted
                                      ? AuthColors.accent
                                      : AuthColors.placeholder,
                                  width: 1.5,
                                ),
                              ),
                              child: widget.accepted
                                  ? Icon(
                                      AuthIcons.check,
                                      size: 14,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: AuthText.terms,
                  children: [
                    const TextSpan(text: 'J’accepte les '),
                    TextSpan(
                      text: 'conditions d’utilisation',
                      style: AuthText.termsLink,
                      recognizer: _terms,
                    ),
                    const TextSpan(text: ' et la '),
                    TextSpan(
                      text: 'politique de confidentialité',
                      style: AuthText.termsLink,
                      recognizer: _privacy,
                    ),
                    const TextSpan(text: '.'),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (widget.errorText != null) AuthFieldError(widget.errorText!),
      ],
    );
  }
}
