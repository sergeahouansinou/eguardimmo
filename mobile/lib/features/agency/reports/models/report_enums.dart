enum ReportStatus(final String label, final String key) {
  draft('Brouillon', 'draft'),
  generated('Généré', 'generated'),
  published('Publié', 'published'),
  superseded('Remplacé', 'superseded'),
  discarded('Abandonné', 'discarded');

  static ReportStatus parse(String value) {
    for (final status in values) {
      if (status.key == value) return status;
    }
    throw FormatException('Statut de compte rendu inconnu : $value');
  }

  bool get isEditable => this == draft || this == generated;
}

enum ReportPeriodKind(final String label, final String key) {
  monthly('Mensuel', 'monthly'),
  quarterly('Trimestriel', 'quarterly'),
  custom('Personnalisé', 'custom');

  static ReportPeriodKind parse(String value) {
    for (final kind in values) {
      if (kind.key == value) return kind;
    }
    throw FormatException('Période de compte rendu inconnue : $value');
  }
}

enum ReportSection(final String label, final String key) {
  rent('Loyers', 'rent'),
  fees('Honoraires', 'fees'),
  payout('Reversements', 'payout'),
  arrears('Impayés', 'arrears'),
  works('Travaux', 'works'),
  receipts('Quittances', 'receipts');

  static ReportSection parse(String value) {
    for (final section in values) {
      if (section.key == value) return section;
    }
    throw FormatException('Section de compte rendu inconnue : $value');
  }
}

enum ReportLineKind(final String label, final String key) {
  rentCalled('Loyer appelé', 'rent_called'),
  rentCollected('Loyer encaissé', 'rent_collected'),
  advance('Avance', 'advance'),
  fee('Honoraires', 'fee'),
  feeVat('TVA sur honoraires', 'fee_vat'),
  works('Travaux', 'works'),
  payout('Reversement', 'payout'),
  adjustment('Régularisation', 'adjustment'),
  arrears('Reste dû', 'arrears');

  static ReportLineKind parse(String value) {
    for (final kind in values) {
      if (kind.key == value) return kind;
    }
    throw FormatException('Ligne de compte rendu inconnue : $value');
  }

  bool get isInformative => this == rentCalled || this == arrears;
}

enum LineDirection(final String key) {
  credit('credit'),
  debit('debit');

  static LineDirection parse(String value) => switch (value) {
    'credit' => credit,
    'debit' => debit,
    _ => throw FormatException('Sens de ligne inconnu : $value'),
  };
}

class const ReportOptions({
  final bool letterhead = true,
  final bool reminderDetail = false,
  final bool receiptsAttached = false,
}) {
  ReportOptions copyWith({
    bool? letterhead,
    bool? reminderDetail,
    bool? receiptsAttached,
  }) => ReportOptions(
    letterhead: letterhead ?? this.letterhead,
    reminderDetail: reminderDetail ?? this.reminderDetail,
    receiptsAttached: receiptsAttached ?? this.receiptsAttached,
  );

  Map<String, Object?> toJson() => {
    'letterhead': letterhead,
    'reminder_detail': reminderDetail,
    'receipts_attached': receiptsAttached,
  };

  @override
  bool operator ==(Object other) =>
      other is ReportOptions &&
      other.letterhead == letterhead &&
      other.reminderDetail == reminderDetail &&
      other.receiptsAttached == receiptsAttached;

  @override
  int get hashCode => Object.hash(letterhead, reminderDetail, receiptsAttached);
}
