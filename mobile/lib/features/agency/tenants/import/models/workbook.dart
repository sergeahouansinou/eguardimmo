class const WorkbookSheet(final String name, final List<List<String>> rows) {}

/// Contenu d'un fichier de tableur : une feuille par onglet XLSX, une seule
/// feuille sans nom pour un CSV.
class const Workbook(
  final List<WorkbookSheet> sheets, {
  final bool isCsv = false,
}) {
  static const maxRows = 20000;

  WorkbookSheet? named(String name) {
    if (isCsv) return sheets.first;
    final wanted = name.trim().toLowerCase();
    for (final sheet in sheets) {
      if (sheet.name.trim().toLowerCase() == wanted) return sheet;
    }
    return null;
  }

  String get sheetNames => sheets.map((sheet) => sheet.name).join(', ');
}
