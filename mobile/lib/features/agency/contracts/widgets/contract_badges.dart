import '../../shared/planche/planche.dart';
import '../models/supplier_contract.dart';

PlancheTone contractStatusTone(ContractStatus status) => switch (status) {
  ContractStatus.draft => PlancheTone.neutral,
  ContractStatus.active => PlancheTone.ok,
  ContractStatus.expired => PlancheTone.danger,
  ContractStatus.terminated => PlancheTone.warning,
  ContractStatus.renewed => PlancheTone.info,
};

PlancheTone contractFrequencyTone(ContractFrequency frequency) =>
    switch (frequency) {
      ContractFrequency.once => PlancheTone.neutral,
      ContractFrequency.weekly => PlancheTone.danger,
      ContractFrequency.biweekly => PlancheTone.warning,
      ContractFrequency.monthly => PlancheTone.info,
      ContractFrequency.quarterly => PlancheTone.ok,
      ContractFrequency.semiannual => PlancheTone.warning,
      ContractFrequency.annual => PlancheTone.ok,
    };

PlancheBadge contractStatusBadge(ContractStatus status) =>
    PlancheBadge(label: status.label, tone: contractStatusTone(status));

PlancheBadge contractFrequencyBadge(ContractFrequency frequency) =>
    PlancheBadge(
      label: frequency.label,
      tone: contractFrequencyTone(frequency),
    );

PlancheBadge contractAutoBadge() => const PlancheBadge(
  label: 'Auto',
  tone: PlancheTone.info,
  icon: PlancheIcons.sync,
);
