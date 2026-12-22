import '../../../../core/services/api_client.dart';
import '../../../../core/services/api_exception.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/services/app_logger.dart';
import '../../../../core/services/file_rejected_exception.dart';
import '../../../../core/services/file_sharer.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/api_error_text.dart';
import '../services/analytics_service.dart';
import '../services/reports_service.dart';
import 'analytics_messages.dart';
import 'hub_period.dart';

/// Issue d'un export : le message d'erreur n'existe que si le fichier n'a pas
/// été remis à la feuille de partage.
class const ExportOutcome({final String? failure}) {
  bool get done => failure == null;
}

/// Exports des rapports. Chaque fichier est demandé au serveur (droits, type
/// et taille y sont contrôlés) puis remis à la feuille de partage du système.
class const ReportExports({
  required final AnalyticsService analytics,
  required final ReportsService reports,
  required final FileSharer sharer,
  required final AppClock clock,
  required final String organization,
}) {
  static const agingUnavailable =
      'La balance âgée n’a pas d’export disponible : le serveur ne propose pas encore ce fichier.';
  static const occupancyUnavailable =
      'Le taux d’occupation n’a pas d’export disponible : le serveur ne propose pas encore ce fichier.';
  static const statementUnavailable =
      'Le relevé du compte propriétaire n’a pas d’export CSV disponible : le serveur ne propose pas encore ce fichier.';
  static const noDocument =
      'Ce compte rendu est encore un brouillon : générez-le pour obtenir le fichier.';
  static const noReport =
      'Aucun compte rendu à exporter : générez d’abord un compte rendu.';
  static const twoFactor =
      'L’export des écritures exige la double authentification : activez-la depuis votre profil.';

  Future<ExportOutcome> revenueCsv(HubPeriod period) {
    final range = period.range(clock.now());
    return _share(
      () => analytics.export(
        organization,
        AnalyticsQuery(from: range.from, to: range.to),
      ),
      'loyers-depenses.csv',
      'text/csv',
      explain: AnalyticsMessages.export,
    );
  }

  Future<ExportOutcome> managementPdf(String reportId, String fileName) =>
      _share(
        () => reports.pdf(organization, reportId),
        fileName,
        'application/pdf',
      );

  Future<ExportOutcome> managementCsv(String reportId, String fileName) =>
      _share(
        () => reports.linesCsv(organization, reportId),
        fileName,
        'text/csv',
        explain: (error) => error.code == 'two_factor_required'
            ? twoFactor
            : ApiErrorText.of(error),
      );

  Future<ExportOutcome> _share(
    Future<DownloadedFile> Function() fetch,
    String fallbackName,
    String mimeType, {
    String Function(ApiException error) explain = ApiErrorText.of,
  }) async {
    try {
      final file = await fetch();
      await sharer.share(
        file.bytes,
        fileName: file.fileName ?? fallbackName,
        mimeType: mimeType,
      );
      return const ExportOutcome();
    } on ApiException catch (error) {
      return ExportOutcome(failure: explain(error));
    } on FileRejectedException catch (error) {
      return ExportOutcome(failure: error.message);
    } on Exception catch (error, stack) {
      const AppLogger().error('Export impossible', error: error, stack: stack);
      return const ExportOutcome(failure: AsyncViewModel.genericFailure);
    }
  }
}
