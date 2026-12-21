import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/state_message.dart';
import '../models/app_user.dart';
import '../viewmodels/session_viewmodel.dart';
import 'require_sign_in.dart';
import 'session_expired_view.dart';

class const SessionGate({
  super.key,
  required final String signedOutMessage,
  required final Widget Function(BuildContext context, AppUser user) builder,
}) extends StatefulWidget {
  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState() extends State<SessionGate> {
  static final _opened = Expando<bool>('session-expired-page');

  void _showExpiredPage(AppUser user) {
    final navigator = Navigator.of(context, rootNavigator: true);
    if (_opened[navigator] ?? false) return;
    _opened[navigator] = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(
        navigator
            .push<Object?>(
              MaterialPageRoute<Object?>(
                builder: (_) => SessionExpiredPage(user: user),
              ),
            )
            .whenComplete(() => _opened[navigator] = false),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionViewModel>();
    return switch (session.state) {
      SessionChecking() => Center(
        child: Semantics(
          label: 'Vérification de la session',
          child: CircularProgressIndicator(),
        ),
      ),
      SignedIn(:final user) => widget.builder(context, user),
      SignedOut(:final lastUser?) => () {
        _showExpiredPage(lastUser);
        return const SizedBox.shrink();
      }(),
      SignedOut(:final notice) => StateMessage(
        icon: Icons.lock_outline_rounded,
        title: 'Connexion requise',
        message: notice ?? widget.signedOutMessage,
        actionLabel: 'Se connecter',
        onAction: () => requireSignIn(context),
      ),
      SessionUnverifiable(:final message) => StateMessage(
        message: message,
        actionLabel: 'Réessayer',
        onAction: session.bootstrap,
      ),
    };
  }
}
