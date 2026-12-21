import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/resend_viewmodel.dart';
import 'auth_blocks.dart';
import 'auth_buttons.dart';
import 'auth_style.dart';

class const ResendAlerts({super.key, required final String limitMessage})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final resend = context.watch<ResendViewModel>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (resend.limitReached) AuthAlert(message: limitMessage),
        if (resend.error != null) ...[
          if (resend.limitReached) const SizedBox(height: 12),
          AuthAlert(message: resend.error!),
        ],
      ],
    );
  }
}

bool resendHasAlert(ResendViewModel resend) =>
    resend.limitReached || resend.error != null;

class const ResendButton({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final resend = context.watch<ResendViewModel>();
    final label = resend.remaining > 0
        ? 'Renvoyer dans ${resend.remaining} s'
        : 'Renvoyer l’e-mail';
    return AuthTextButton(
      label: label,
      icon: AuthIcons.refresh,
      wide: true,
      onPressed: resend.canResend ? resend.resend : null,
    );
  }
}

class const ResendToast({super.key}) extends StatefulWidget {
  @override
  State<ResendToast> createState() => _ResendToastState();
}

class _ResendToastState() extends State<ResendToast> {
  ResendViewModel? _resend;
  Timer? _timer;
  bool _visible = false;
  bool _present = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final resend = context.read<ResendViewModel>();
    if (!identical(resend, _resend)) {
      _resend?.removeListener(_changed);
      _resend = resend..addListener(_changed);
    }
  }

  void _changed() {
    final present = _resend?.notice != null;
    if (present == _present) return;
    _present = present;
    _timer?.cancel();
    if (!present) {
      if (_visible && mounted) setState(() => _visible = false);
      return;
    }
    if (mounted) setState(() => _visible = true);
    _timer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _resend?.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notice = _resend?.notice;
    if (!_visible || notice == null) return const SizedBox.shrink();
    return AuthToast(notice);
  }
}
