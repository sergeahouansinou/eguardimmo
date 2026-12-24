import '../../../../core/services/api_client.dart';
import '../../../../core/services/api_exception.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/json_reader.dart';
import '../models/home_blocks.dart';

/// Blocs complémentaires de l'accueil agence. Un bloc réservé à d'autres
/// rôles (403) devient `null` : l'écran le masque au lieu d'afficher une panne.
class const AgencyHomeService(final ApiClient _api) {
  static final _segment = RegExp(r'^[A-Za-z0-9-]{1,64}$');

  Future<ParkHealth?> park(String organization) => _guard(
    () async => ParkHealth.fromJson(
      Json.object(
        await _api.get(
          '${_base(organization)}/reporting/portfolio',
          query: {'per_page': 100},
        ),
        'parc',
      ),
    ),
  );

  Future<LandlordCounters?> counters(String organization, DateTime now) =>
      _guard(
        () async => LandlordCounters.fromJson(
          Json.data(
            await _api.get(
              '${_base(organization)}/reporting/home/landlord',
              query: {'month': _month(now)},
            ),
            'compteurs',
          ),
        ),
      );

  Future<MonthSpend?> spend(String organization, DateTime now) => _guard(
    () async => MonthSpend.fromJson(
      Json.data(
        await _api.get(
          '${_base(organization)}/reporting/finance/revenue-expenses',
          query: {
            'from': Formatters.isoDate(DateTime(now.year, now.month)),
            'to': Formatters.isoDate(DateTime(now.year, now.month + 1, 0)),
          },
        ),
        'dépenses',
      ),
    ),
  );

  Future<List<WeekEvent>?> week(String organization, DateTime now) => _guard(
    () async => [
      for (final entry in Json.dataList(
        await _api.get(
          '${_base(organization)}/planning/events',
          query: {
            'from': Formatters.isoDate(DateTime(now.year, now.month, now.day)),
            'to': Formatters.isoDate(
              DateTime(now.year, now.month, now.day + 7),
            ),
          },
        ),
        'agenda',
      ))
        WeekEvent.fromJson(Json.object(entry, 'événement')),
    ],
  );

  Future<List<LiveEntry>?> live(String organization) => _guard(
    () async => [
      for (final entry in Json.dataList(
        await _api.get(
          '${_base(organization)}/activity',
          query: {'per_page': 5},
        ),
        'activité',
      ))
        LiveEntry.fromJson(Json.object(entry, 'activité')),
    ],
  );

  Future<MessagingUnread?> unreadMessages(String organization) => _guard(
    () async => MessagingUnread.fromJson(
      Json.data(
        await _api.get('${_base(organization)}/conversations/unread'),
        'messages non lus',
      ),
    ),
  );

  Future<T?> _guard<T>(Future<T> Function() read) async {
    try {
      return await read();
    } on ApiException catch (error) {
      if (error.isForbidden) return null;
      rethrow;
    }
  }

  String _month(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}';

  String _base(String organization) {
    if (!_segment.hasMatch(organization)) {
      throw const FormatException('Identifiant d’organisation invalide');
    }
    return '/org/$organization';
  }
}
