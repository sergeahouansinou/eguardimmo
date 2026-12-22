import '../../../../../../core/state/idempotent_writes.dart';
import '../../../../../../core/widgets/status_pill.dart';
import '../../common/models/charges_enums.dart';

abstract final class ExpenseText() {
  static const filterSettlements = [
    ExpenseSettlement.trust,
    ExpenseSettlement.ownFundsAdvance,
    ExpenseSettlement.paidByOwner,
    ExpenseSettlement.none,
  ];

  static const payableSettlements = [
    ExpenseSettlement.trust,
    ExpenseSettlement.ownFundsAdvance,
    ExpenseSettlement.paidByOwner,
  ];

  static const List<(ExpenseStatus?, String)> statusChoices = [
    (null, 'Toutes'),
    (ExpenseStatus.recorded, 'Enregistrées'),
    (ExpenseStatus.pendingApproval, 'En attente'),
    (ExpenseStatus.cancelled, 'Annulées'),
  ];

  static String settlement(ExpenseSettlement value) => switch (value) {
    ExpenseSettlement.trust => 'Fonds du mandant',
    ExpenseSettlement.ownFundsAdvance => 'Avance sur fonds propres',
    ExpenseSettlement.paidByOwner => 'Payée par le propriétaire',
    ExpenseSettlement.none => 'Relevé du syndic',
    ExpenseSettlement.bank => 'Banque',
    ExpenseSettlement.cash => 'Espèces',
  };

  static String kind(ExpenseKind value) => switch (value) {
    ExpenseKind.payment => 'Dépense payée',
    ExpenseKind.coOwnershipStatement => 'Relevé du syndic',
  };

  static PillTone statusTone(ExpenseStatus status) => switch (status) {
    ExpenseStatus.pendingApproval => PillTone.warning,
    ExpenseStatus.recorded => PillTone.success,
    ExpenseStatus.cancelled => PillTone.neutral,
  };

  static String? field(WriteRefused? refused, String name) =>
      refused?.fieldErrors[name]?.firstOrNull;

  static String refusal(WriteRefused refused) {
    final details = {
      for (final messages in refused.fieldErrors.values) ...messages,
    };
    return [
      refused.message,
      ...details.where((d) => d != refused.message),
    ].join(' ');
  }
}
