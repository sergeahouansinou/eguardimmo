class const ImportSettings({
  required final String sheet,
  required final int firstRow,
  required final String name,
  final String firstName = '',
  final String email = '',
  final String phone = '',
  final String address = '',
}) {
  static int? columnIndex(String letter) {
    final trimmed = letter.trim();
    if (!RegExp(r'^[A-Za-z]$').hasMatch(trimmed)) return null;
    return trimmed.toUpperCase().codeUnitAt(0) - 65;
  }
}
