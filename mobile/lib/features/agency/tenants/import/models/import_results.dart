class const ImportedPerson({
  required final String name,
  required final String detail,
}) {
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final letters = [for (final part in parts.take(2)) part.substring(0, 1)];
    return letters.join().toUpperCase();
  }
}

class const ImportProblem({
  required final int line,
  required final String title,
  required final String hint,
}) {}

enum ImportFailureKind() {
  invalid,
  duplicate,
}

sealed class const ImportOutcome();

final class const ImportSuccess({
  required final int count,
  required final List<ImportedPerson> preview,
}) extends ImportOutcome {
  int get more => count - preview.length;
}

final class const ImportFailure({
  required final ImportFailureKind kind,
  required final int total,
  required final List<ImportProblem> problems,
}) extends ImportOutcome {
  int get hidden => total - problems.length;
}
