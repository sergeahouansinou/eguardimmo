import '../../../../../core/state/idempotent_writes.dart';
import '../../../../agency/models/portfolio.dart';
import '../../../../agency/services/agency_service.dart';
import '../models/bank_rule.dart';
import '../services/banking_service.dart';
import '../services/reconciliation_service.dart';
import 'banking_viewmodel.dart';

class const RulesData({
  required final List<BankRule> rules,
  required final String currency,
}) {}

class RulesViewModel(
  final BankingService _banking,
  final ReconciliationService _service,
  final String organization, {
  super.logger,
}) extends BankingViewModel<RulesData> {
  @override
  Future<RulesData> fetch() async {
    final (rules, currency) = await parallel2(
      _service.rules(organization),
      _banking.currency(organization),
    );
    return RulesData(rules: rules, currency: currency);
  }
}

/// Formulaire d'une règle : la devise et les baux proposés viennent du serveur.
class const RuleFormData({
  required final String currency,
  required final List<AgencyLease> leases,
}) {}

class RuleFormViewModel(
  final BankingService _banking,
  final ReconciliationService _service,
  final AgencyService _agency,
  final String organization, {
  final BankRule? rule,
  super.logger,
}) extends BankingViewModel<RuleFormData> with IdempotentWrites<RuleFormData> {
  @override
  Future<RuleFormData> fetch() async {
    final (currency, leases) = await parallel2(
      _banking.currency(organization),
      _agency.leases(organization, phase: 'running'),
    );
    return RuleFormData(currency: currency, leases: leases);
  }

  Future<WriteResult> save(BankRuleDraft draft) {
    final current = rule;
    return write('rule|${current?.id}|${draft.toJson()}', (_) async {
      if (current == null) {
        await _service.createRule(organization, draft);
      } else {
        await _service.updateRule(
          organization,
          current.id,
          draft,
          lockVersion: current.lockVersion,
        );
      }
    });
  }
}
