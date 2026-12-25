import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/planche/planche.dart';
import '../../models/pro_application.dart';
import '../../models/pro_enums.dart';
import '../pro_colors.dart';

/// Bloc `.hv` de la maquette 56 : l'état de la demande en grand. En cours, le
/// message change toutes les 5 s et la pastille pulse.
class const RequestHero({
  super.key,
  required final ProApplication application,
  required final VoidCallback onHome,
  required final VoidCallback onCorrect,
  required final VoidCallback onEnter,
}) extends StatefulWidget {
  static const waitMessages = [
    'Formulaire envoyé à l’équipe…',
    'Validation du compte en cours…',
    'L’équipe analyse votre demande…',
    'Vérification de vos documents…',
    'Finalisation de la vérification…',
  ];

  @override
  State<RequestHero> createState() => _RequestHeroState();
}

class _RequestHeroState()
    extends State<RequestHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  Timer? _ticker;
  int _tick = 0;

  @override
  void initState() {
    super.initState();
    if (widget.application.isPending) {
      _ticker = Timer.periodic(const Duration(seconds: 5), (_) {
        if (mounted) {
          setState(() => _tick = (_tick + 1) % RequestHero.waitMessages.length);
        }
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.application.isPending &&
        !MediaQuery.disableAnimationsOf(context)) {
      if (!_pulse.isAnimating) _pulse.repeat();
    } else {
      _pulse.stop();
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final application = widget.application;
    final (color, icon, title, text) = switch (application.status) {
      ProStatus.pending => (
        ProColors.deep,
        PlancheIcons.checkmark,
        'Demande reçue',
        RequestHero.waitMessages[_tick],
      ),
      ProStatus.rejected => (
        ProColors.rejected,
        PlancheIcons.exclamationmark,
        'Demande non validée',
        'Votre demande n’a pas pu être validée. Vérifiez vos informations et soumettez-la à nouveau.',
      ),
      ProStatus.approved => (
        ProColors.deep,
        PlancheIcons.checkmarkSealFill,
        'Votre agence est prête',
        'Votre espace professionnel est activé. Bienvenue dans le niveau Pro.',
      ),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Center(
            child: ExcludeSemantics(
              child: SizedBox.square(
                dimension: 72,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    if (application.isPending)
                      Positioned.fill(
                        child: AnimatedBuilder(
                          animation: _pulse,
                          builder: (context, _) => Opacity(
                            opacity: 1 - _pulse.value,
                            child: Transform.scale(
                              scale: 1.1 + _pulse.value * .3,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: PlancheColors.onAccent,
                                    width: 1,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    Container(
                      width: 72,
                      height: 72,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: ProColors.veil,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        icon,
                        size: 36,
                        color: PlancheColors.onAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                height: 28 / 22,
                fontWeight: FontWeight.w600,
                color: PlancheColors.onAccent,
              ),
            ),
          ),
          Semantics(
            liveRegion: application.isPending,
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                height: 18 / 13,
                color: Color(0xE0FFFFFF),
              ),
            ),
          ),
          if (application.isPending) const Center(child: _AverageTime()),
          if (application.isRejected)
            _WhiteButton(
              label: 'Corriger et renvoyer',
              icon: PlancheIcons.arrowClockwise,
              onTap: widget.onCorrect,
            ),
          if (application.isApproved)
            _WhiteButton(
              label: 'Accéder à mon espace',
              icon: PlancheIcons.arrowRight,
              iconAfter: true,
              onTap: widget.onEnter,
            ),
          PlancheTappable(
            onTap: widget.onHome,
            minHeight: 40,
            semanticLabel: 'Retour à l’accueil',
            builder: (context, _) => const Center(
              child: Text(
                'Retour à l’accueil',
                style: TextStyle(
                  fontSize: 13,
                  height: 18 / 13,
                  fontWeight: FontWeight.w600,
                  color: PlancheColors.onAccent,
                  decoration: TextDecoration.underline,
                  decorationColor: PlancheColors.onAccent,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class const _AverageTime() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 28),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0x2EFFFFFF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          ExcludeSemantics(
            child: Icon(
              PlancheIcons.clock,
              size: 15,
              color: PlancheColors.onAccent,
            ),
          ),
          Flexible(
            child: Text(
              'Temps moyen : 24 à 48 heures',
              style: TextStyle(
                fontSize: 12,
                height: 16 / 12,
                fontWeight: FontWeight.w600,
                color: PlancheColors.onAccent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class const _WhiteButton({
  required final String label,
  required final IconData icon,
  required final VoidCallback onTap,
  final bool iconAfter = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final glyph = ExcludeSemantics(
      child: Icon(icon, size: 18, color: ProColors.deep),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: PlancheTappable(
        onTap: onTap,
        minHeight: 44,
        focusRadius: 10,
        semanticLabel: label,
        builder: (context, pressed) => Container(
          constraints: const BoxConstraints(minHeight: 44),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: pressed
                ? EgBrightness.pick(
                    const Color(0xFFEAF2F4),
                    EgTokens.darkBgMuted,
                  )
                : PlancheColors.onAccent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              if (!iconAfter) glyph,
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    height: 20 / 14,
                    fontWeight: FontWeight.w700,
                    color: ProColors.deep,
                  ),
                ),
              ),
              if (iconAfter) glyph,
            ],
          ),
        ),
      ),
    );
  }
}
