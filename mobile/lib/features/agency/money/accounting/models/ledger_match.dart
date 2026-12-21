import '../../../../../core/utils/json_reader.dart';

class const LedgerMatch(final String id, final String code) {
  factory LedgerMatch.fromJson(Map<String, Object?> json) =>
      LedgerMatch(Json.string(json, 'id'), Json.string(json, 'code'));
}
