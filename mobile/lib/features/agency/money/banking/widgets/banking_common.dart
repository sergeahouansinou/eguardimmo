import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/models/money.dart';
import '../../../../../core/reauth/reauth_guard.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../viewmodels/money_access_viewmodel.dart';
import '../models/bank_enums.dart';
import '../viewmodels/banking_viewmodel.dart';

ReauthRunner reauthRunnerOf(BuildContext context) =>
    (action) => ReauthGuard.runWrite(context, action);

/// Indication d'affichage seulement : le serveur applique les droits.
bool canWriteDomain(BuildContext context, String domain, {bool listen = true}) {
  final viewModel = listen
      ? context.watch<MoneyAccessViewModel>()
      : context.read<MoneyAccessViewModel>();
  final access = viewModel.state.dataOrNull;
  return access?.canWrite(domain) ?? false;
}

String signedMoney(Money amount, Direction direction) {
  final text = Money(amount.minor.abs(), amount.currency).text;
  return direction == Direction.credit ? '+ $text' : '− $text';
}

PillTone toneOfState(LineState state) => switch (state) {
  LineState.unmatched => PillTone.warning,
  LineState.matched => PillTone.success,
  LineState.ignored => PillTone.neutral,
};

PillTone toneOfConfidence(Confidence confidence) => switch (confidence) {
  Confidence.exact => PillTone.success,
  Confidence.strong => PillTone.info,
  Confidence.weak => PillTone.neutral,
};

String dayText(DateTime day) => Formatters.dateLong(day);

void showSnack(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));

/// Annonce le résultat d'une écriture : succès, refus du serveur ou rien
/// (double soumission, preuve d'identité refusée). Renvoie vrai si réussie.
bool announce(
  BuildContext context,
  WriteResult result,
  String success, {
  void Function(String message)? onRefused,
}) {
  switch (result) {
    case WriteDone():
      showSnack(context, success);
      return true;
    case WriteRefused(:final message):
      if (onRefused != null) {
        onRefused(message);
      } else {
        showSnack(context, message);
      }
      return false;
    case WriteIgnored():
      return false;
  }
}
