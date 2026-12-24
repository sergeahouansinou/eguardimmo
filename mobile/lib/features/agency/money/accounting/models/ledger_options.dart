/// Réglages du grand livre : période et inclusions facultatives.
class const LedgerOptions({
  required final DateTime from,
  required final DateTime to,
  final bool fees = true,
  final bool charges = false,
}) {
  factory LedgerOptions.defaults(DateTime today) => LedgerOptions(
    from: DateTime(today.year),
    to: DateTime(today.year, today.month, today.day),
  );

  bool get periodIsInvalid => from.isAfter(to);

  int get periodDays => to.difference(from).inDays;

  LedgerOptions copyWith({
    DateTime? from,
    DateTime? to,
    bool? fees,
    bool? charges,
  }) => LedgerOptions(
    from: from ?? this.from,
    to: to ?? this.to,
    fees: fees ?? this.fees,
    charges: charges ?? this.charges,
  );

  @override
  bool operator ==(Object other) =>
      other is LedgerOptions &&
      other.from == from &&
      other.to == to &&
      other.fees == fees &&
      other.charges == charges;

  @override
  int get hashCode => Object.hash(from, to, fees, charges);
}
