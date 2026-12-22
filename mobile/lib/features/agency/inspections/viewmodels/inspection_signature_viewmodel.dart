import '../../../../core/services/app_clock.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../capture/capture_models.dart';
import '../models/inspection.dart';
import '../models/inspection_commands.dart';
import '../models/inspection_detail.dart';
import '../services/agency_inspections_service.dart';
import '../services/inspection_report_builder.dart';

enum SignatureStep() {
  info,
  inspector,
  client,
  done,
}

/// Clôture et signature (planche 110) : client présent, signature de l'agent,
/// signature ou refus motivé du client, puis publication au locataire. Le PDF
/// est rédigé et signé sur l'appareil, le serveur enregistre ce qui est
/// déclaré. Le numéro de version de la fiche protège contre une clôture
/// concurrente.
class InspectionSignatureViewModel(
  final AgencyInspectionsService _service,
  final InspectionReportBuilder _builder,
  final AppClock _clock,
  final String organization,
  final String id,
  final String agentName,
  final String agency, {
  super.logger,
}) extends AsyncViewModel<InspectionDetail>
    with IdempotentWrites<InspectionDetail> {
  static final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static const agentCapacity = 'Agent';
  static const clientCapacity = 'Locataire';
  static const emailInvalid = 'Adresse e-mail invalide.';
  static const emailHelp =
      'Le client recevra un e-mail pour accéder à son espace.';
  static const reasonRequired = 'Saisissez le motif du refus.';

  SignatureStep _step = SignatureStep.info;
  String _firstName = '';
  String _lastName = '';
  String _email = '';
  ElementPhotoUpload? _identity;
  SignatureImage? _inspectorSignature;
  bool _tried = false;
  bool _prefilled = false;

  SignatureStep get step => _step;
  String get firstName => _firstName;
  String get lastName => _lastName;
  String get email => _email;
  ElementPhotoUpload? get identity => _identity;
  bool get firstNameBad => _tried && _firstName.trim().isEmpty;
  bool get lastNameBad => _tried && _lastName.trim().isEmpty;
  bool get emailBad => _tried && !_email.trim().isValidEmail;
  String get emailHelpText => emailBad ? emailInvalid : emailHelp;
  bool get inspectorSigned => _inspectorSignature != null;
  String get clientName => '$_firstName $_lastName'.trim();

  @override
  Future<InspectionDetail> fetch() async {
    final inspection = await _service.inspection(organization, id);
    final rows = await _service.rows(organization, leaseId: inspection.leaseId);
    final detail = InspectionDetail(
      inspection: inspection,
      context: rows.where((row) => row.id == id).firstOrNull,
    );
    if (!inspection.isInProgress) {
      _step = SignatureStep.done;
    } else if (!_prefilled) {
      _prefilled = true;
      _prefill(detail);
    }
    return detail;
  }

  void _prefill(InspectionDetail detail) {
    final tenant = detail.context?.tenantNames.firstOrNull;
    if (tenant == null) return;
    final parts = tenant.trim().split(RegExp(r'\s+'));
    _firstName = parts.first;
    _lastName = parts.skip(1).join(' ');
  }

  void setFirstName(String value) {
    _firstName = value;
    notifySafely();
  }

  void setLastName(String value) {
    _lastName = value;
    notifySafely();
  }

  void setEmail(String value) {
    _email = value;
    notifySafely();
  }

  void setIdentity(ElementPhotoUpload? photo) {
    _identity = photo;
    notifySafely();
  }

  bool continueToSignatures() {
    _tried = true;
    final valid =
        _firstName.trim().isNotEmpty &&
        _lastName.trim().isNotEmpty &&
        _email.trim().isValidEmail;
    if (valid) _step = SignatureStep.inspector;
    notifySafely();
    return valid;
  }

  void previous() {
    _step = switch (_step) {
      SignatureStep.client => SignatureStep.inspector,
      SignatureStep.inspector => SignatureStep.info,
      final other => other,
    };
    notifySafely();
  }

  void confirmInspector(SignatureImage signature) {
    _inspectorSignature = signature;
    _step = SignatureStep.client;
    notifySafely();
  }

  /// Le client signe : l'état est clôturé avec les deux signatures.
  Future<WriteResult> confirmClient(SignatureImage signature) =>
      _close(clientSignature: signature);

  /// Le client refuse de signer : le refus motivé est consigné sur le rapport.
  Future<WriteResult> refuseClient(String reason) =>
      _close(refusalReason: reason.trim());

  static bool reasonValid(String reason) {
    final length = reason.trim().length;
    return length >= 2 && length <= 500;
  }

  Future<WriteResult> _close({
    SignatureImage? clientSignature,
    String? refusalReason,
  }) async {
    final detail = state.dataOrNull;
    final agentSignature = _inspectorSignature;
    if (detail == null || agentSignature == null) {
      return const WriteIgnored();
    }
    final today = _today;
    final agent = CaptureSignature(
      name: agentName,
      capacity: agentCapacity,
      image: agentSignature,
      decidedOn: today,
    );
    final client = CaptureSignature(
      name: '$_firstName $_lastName'.trim(),
      capacity: clientCapacity,
      image: clientSignature,
      refusalReason: refusalReason,
      decidedOn: today,
    );
    final result = await write(
      'close|$id|${detail.inspection.lockVersion}|${refusalReason ?? 'signed'}',
      (_) async {
        final pdf = await _builder.build(
          organization: organization,
          inspection: detail.inspection,
          context: detail.context,
          agency: agency,
          signatures: [agent, client],
        );
        await _service.close(
          organization,
          id,
          CloseCommand(
            lockVersion: detail.inspection.lockVersion,
            pdf: InspectionPdf(
              bytes: pdf,
              name: '${detail.inspection.reference}.pdf',
            ),
            signatories: [?agent.toSignatory(), ?client.toSignatory()],
            client: InspectionClient(
              firstName: _firstName.trim(),
              lastName: _lastName.trim(),
              email: _email.trim(),
            ),
            identityPhoto: _identity,
          ),
        );
      },
    );
    if (result is WriteDone) {
      _step = SignatureStep.done;
      await load();
    } else if (result is WriteRefused && result.status == 409) {
      await load();
    }
    return result;
  }

  Future<WriteResult> publish() async {
    final result = await write(
      'publish|$id',
      (_) => _service.publish(organization, id),
    );
    if (result is WriteDone ||
        (result is WriteRefused && result.status == 409)) {
      await load();
    }
    return result;
  }

  DateTime get _today {
    final now = _clock.now();
    return DateTime(now.year, now.month, now.day);
  }
}

extension on String {
  bool get isValidEmail =>
      InspectionSignatureViewModel._emailPattern.hasMatch(this);
}
