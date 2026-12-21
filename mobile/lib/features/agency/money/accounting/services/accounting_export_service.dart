import '../../../../../core/services/api_client.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/utils/path_ids.dart';

enum ExportFormat(final String key, final String label, final String mimeType) {
  pdf('pdf', 'PDF', 'application/pdf'),
  csv('csv', 'CSV', 'text/csv'),
}

/// Exports produits par le serveur (PDF et CSV) : mêmes filtres que les
/// écrans de lecture, fichier reçu tel quel.
class const AccountingExportService(final ApiClient _api) {
  Future<DownloadedFile> ledger(
    String organization, {
    required ExportFormat format,
    required String account,
    required String currency,
    required DateTime from,
    required DateTime to,
    String? party,
  }) => _fetch(organization, '/ledger/export', format, {
    'account': PathIds.uuid(account),
    'currency': currency,
    'from': Formatters.isoDate(from),
    'to': Formatters.isoDate(to),
    if (party != null) 'party': PathIds.uuid(party),
  });

  Future<DownloadedFile> trialBalance(
    String organization, {
    required ExportFormat format,
    required String currency,
    required DateTime from,
    required DateTime to,
  }) => _fetch(organization, '/accounts/export', format, {
    'currency': currency,
    'from': Formatters.isoDate(from),
    'to': Formatters.isoDate(to),
  });

  Future<DownloadedFile> leaseStatement(
    String organization,
    String lease, {
    required ExportFormat format,
    required String currency,
    required DateTime from,
    required DateTime to,
  }) => _fetch(
    organization,
    '/leases/${PathIds.uuid(lease)}/statement/export',
    format,
    {
      'currency': currency,
      'from': Formatters.isoDate(from),
      'to': Formatters.isoDate(to),
    },
  );

  Future<DownloadedFile> _fetch(
    String organization,
    String route,
    ExportFormat format,
    Map<String, String> query,
  ) {
    final uri = Uri(
      path: '/org/${PathIds.segment(organization)}/accounting$route',
      queryParameters: {...query, 'format': format.key},
    );
    return _api.fetchFile(
      uri.toString(),
      allowedContentTypes: {format.mimeType},
    );
  }
}
