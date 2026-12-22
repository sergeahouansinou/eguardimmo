import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/reauth/guarded_write.dart';
import '../../../core/widgets/planche/planche.dart';
import '../models/security_overview.dart';
import '../services/account_service.dart';
import '../viewmodels/security_viewmodel.dart';
import '../viewmodels/two_factor_viewmodel.dart';
import '../widgets/account_scroll.dart';
import '../widgets/planche_session_gate.dart';
import '../widgets/proof/account_proof.dart';
import '../widgets/two_factor/active_step.dart';
import '../widgets/two_factor/codes_step.dart';
import '../widgets/two_factor/intro_step.dart';
import '../widgets/two_factor/scan_step.dart';

/// Maquette 45 : « Double authentification ».
class const TwoFactorScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheSessionGate(
      title: 'Double authentification',
      signedOutMessage: 'Connectez-vous pour gérer la double authentification.',
      builder: (context, _) => const _TwoFactorView(),
    );
  }
}

class const _TwoFactorView() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SecurityViewModel>();
    return PlancheScaffold(
      title: 'Double authentification',
      body: PlancheLoadBody<SecuritySnapshot>(
        state: viewModel.state,
        onRetry: viewModel.load,
        emptyBuilder: (_) => const SizedBox.shrink(),
        builder: (context, snapshot) =>
            _Flow(status: snapshot.overview.twoFactor),
      ),
    );
  }
}

class const _Flow({required final TwoFactorStatus status})
    extends StatefulWidget {
  @override
  State<_Flow> createState() => _FlowState();
}

class _FlowState() extends State<_Flow> {
  late final TwoFactorViewModel _flow;
  late final AccountService _service;

  @override
  void initState() {
    super.initState();
    _service = context.read<AccountService>();
    _flow = TwoFactorViewModel(_service, initial: widget.status);
  }

  @override
  void dispose() {
    _flow.dispose();
    super.dispose();
  }

  String? _fieldError(GuardedOutcome outcome, String key) {
    switch (outcome) {
      case GuardedDone() || GuardedCancelled():
        return null;
      case GuardedRefused(:final message, :final fieldErrors):
        final field = fieldErrors[key]?.firstOrNull;
        if (field != null) return field;
        showPlancheToast(context, message, warning: true);
        return null;
    }
  }

  Future<String?> _start(String password) async {
    final outcome = await _flow.exclusive(
      () => AccountProof(_service).run<bool>(context, () async {
        await _flow.start();
        return true;
      }, password: password),
    );
    if (outcome == null || !mounted) return null;
    return _fieldError(outcome, AccountProof.passwordKey);
  }

  Future<String?> _verify(String code) async {
    final outcome = await _flow.exclusive(
      () => guardedWrite<bool>(context, () async {
        await _flow.confirm(code);
        return true;
      }),
    );
    if (outcome == null || !mounted) return null;
    if (outcome is GuardedRefused && outcome.status == 422) {
      return AccountProof.wrongCode;
    }
    return _fieldError(outcome, AccountProof.codeKey);
  }

  Future<void> _regenerate() async {
    final outcome = await _flow.exclusive(
      () => AccountProof(_service).run<bool>(context, () async {
        await _flow.regenerate();
        return true;
      }),
    );
    if (outcome == null || !mounted) return;
    _fieldError(outcome, AccountProof.codeKey);
  }

  Future<String?> _disable(String code) async {
    final outcome = await _flow.exclusive(
      () => AccountProof(_service).runWithCode<bool>(context, () async {
        await _flow.disable();
        return true;
      }, code: code),
    );
    if (outcome == null || !mounted) return null;
    if (outcome is GuardedDone) {
      showPlancheToast(context, 'Double authentification désactivée');
      unawaited(context.read<SecurityViewModel>().load());
    }
    return _fieldError(outcome, AccountProof.codeKey);
  }

  void _finish() {
    final regenerated = _flow.regenerated;
    final count = _flow.codes.length;
    _flow.finish(
      TwoFactorStatus(
        enabled: true,
        enabledAt: regenerated ? _flow.status.enabledAt : DateTime.now(),
        backupCodesRemaining: count,
        backupCodesTotal: count,
        pending: false,
      ),
    );
    showPlancheToast(
      context,
      regenerated
          ? 'Nouveaux codes de secours générés'
          : 'Double authentification activée',
    );
    unawaited(context.read<SecurityViewModel>().load());
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _flow,
      builder: (context, _) {
        final setup = _flow.setup;
        final step = switch (_flow.step) {
          TwoFactorStep.intro => IntroStep(
            key: const ValueKey('intro'),
            pending: _flow.status.pending,
            busy: _flow.busy,
            onStart: _start,
          ),
          TwoFactorStep.scan when setup != null => ScanStep(
            key: const ValueKey('scan'),
            setup: setup,
            busy: _flow.busy,
            onBack: _flow.back,
            onVerify: _verify,
          ),
          TwoFactorStep.scan => const SizedBox.shrink(),
          TwoFactorStep.codes => CodesStep(
            key: const ValueKey('codes'),
            codes: _flow.codes,
            regenerated: _flow.regenerated,
            onFinish: _finish,
          ),
          TwoFactorStep.active => ActiveStep(
            key: const ValueKey('active'),
            status: _flow.status,
            busy: _flow.busy,
            onRegenerate: _regenerate,
            onDisable: _disable,
          ),
        };
        return AccountScroll(
          children: [
            if (_flow.step != TwoFactorStep.active)
              PlancheSteps(total: 3, current: _flow.stepIndex),
            step,
          ],
        );
      },
    );
  }
}
