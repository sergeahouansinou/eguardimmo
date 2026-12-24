import 'package:flutter/foundation.dart';

import '../models/security_overview.dart';
import '../services/account_service.dart';

enum TwoFactorStep() {
  intro,
  scan,
  codes,
  active,
}

/// Parcours de la double authentification (maquette 45). Le secret et les
/// codes de secours ne vivent qu'en mémoire : ils sont effacés dès que
/// l'étape suivante est atteinte ou que l'écran se ferme, jamais écrits sur
/// l'appareil ni journalisés. Les écritures laissent remonter l'ApiException :
/// l'écran les range avec `AccountProof` sous [exclusive].
class TwoFactorViewModel(
  final AccountService _service, {
  required final TwoFactorStatus initial,
}) extends ChangeNotifier {
  late TwoFactorStatus _status = initial;
  TwoFactorStep _step = initial.enabled
      ? TwoFactorStep.active
      : TwoFactorStep.intro;
  TwoFactorSetup? _setup;
  List<String> _codes = const [];
  bool _regenerated = false;
  bool _busy = false;
  bool _disposed = false;

  TwoFactorStep get step => _step;
  TwoFactorStatus get status => _status;
  TwoFactorSetup? get setup => _setup;
  List<String> get codes => _codes;
  bool get regenerated => _regenerated;
  bool get busy => _busy;

  int get stepIndex => switch (_step) {
    TwoFactorStep.intro => 0,
    TwoFactorStep.scan => 1,
    _ => 2,
  };

  Future<void> start() async {
    _setup = await _service.startTwoFactor();
    _step = TwoFactorStep.scan;
    _notify();
  }

  Future<void> confirm(String code) async {
    _codes = await _service.confirmTwoFactor(code);
    _setup = null;
    _regenerated = false;
    _step = TwoFactorStep.codes;
    _notify();
  }

  Future<void> regenerate() async {
    _codes = await _service.regenerateRecoveryCodes();
    _regenerated = true;
    _step = TwoFactorStep.codes;
    _notify();
  }

  Future<void> disable() async {
    await _service.disableTwoFactor();
    _status = TwoFactorStatus(
      enabled: false,
      enabledAt: null,
      backupCodesRemaining: 0,
      backupCodesTotal: 0,
      pending: false,
    );
    _step = TwoFactorStep.intro;
    _notify();
  }

  void back() {
    _setup = null;
    _step = TwoFactorStep.intro;
    _notify();
  }

  /// Les codes ont été conservés : l'écran recharge l'état réel du serveur.
  void finish(TwoFactorStatus fresh) {
    _codes = const [];
    _status = fresh;
    _step = fresh.enabled ? TwoFactorStep.active : TwoFactorStep.intro;
    _notify();
  }

  /// Verrou de tout l'enchaînement d'une écriture (lecture préalable, preuve,
  /// écriture) : un second appel pendant qu'il est tenu ne fait rien et
  /// renvoie null, jamais un succès.
  Future<T?> exclusive<T extends Object>(Future<T> Function() action) async {
    if (_busy) return null;
    _busy = true;
    _notify();
    try {
      return await action();
    } finally {
      _busy = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _setup = null;
    _codes = const [];
    super.dispose();
  }
}
