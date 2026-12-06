import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';

enum RuledPosition() {
  only,
  first,
  middle,
  last;

  static RuledPosition of(int index, int count) => switch (index) {
    _ when count == 1 => only,
    0 => first,
    _ when index == count - 1 => last,
    _ => middle,
  };

  bool get opensGroup => this == only || this == first;
  bool get closesGroup => this == only || this == last;
}

/// Ligne d'un registre : un seul cadre fin pour tout le groupe, un filet
/// entre deux lignes. Les cartes posées dedans perdent leur propre cadre.
class const RuledItem({
  super.key,
  required final RuledPosition position,
  required final Widget child,
}) extends StatelessWidget {
  static bool isInside(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_RuledScope>() != null;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    const outer = Radius.circular(AppRadius.md);
    const inner = Radius.circular(AppRadius.md - 1);
    final top = position.opensGroup;
    final bottom = position.closesGroup;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.border,
        borderRadius: BorderRadius.vertical(
          top: top ? outer : Radius.zero,
          bottom: bottom ? outer : Radius.zero,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(1, top ? 1 : 0, 1, 1),
        child: ClipRRect(
          borderRadius: BorderRadius.vertical(
            top: top ? inner : Radius.zero,
            bottom: bottom ? inner : Radius.zero,
          ),
          child: Material(
            color: p.surface,
            child: _RuledScope(child: child),
          ),
        ),
      ),
    );
  }
}

class const _RuledScope({required super.child}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_RuledScope oldWidget) => false;
}

/// Groupe court et fixe (accès rapides, réglages) rendu en registre.
class const RuledGroup({super.key, required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++)
          RuledItem(
            position: RuledPosition.of(i, children.length),
            child: children[i],
          ),
      ],
    );
  }
}

/// Titre discret d'un groupe, posé au-dessus du cadre.
class const SectionLabel({
  super.key,
  required final String title,
  final Widget? trailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.xs,
        bottom: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(color: context.palette.textMuted),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Colonne qui trace un filet entre deux lignes consécutives de même nature
/// (clé-valeur, cartes d'une liste), jamais autour d'un espacement.
class const RuledColumn({super.key, required final List<Widget> children})
    extends StatelessWidget {
  static bool _ruled(Widget previous, Widget current) =>
      previous is! SizedBox &&
      previous.runtimeType == current.runtimeType &&
      previous is! Text;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0 && _ruled(children[i - 1], children[i]))
            const Divider(height: 1),
          children[i],
        ],
      ],
    );
  }
}
