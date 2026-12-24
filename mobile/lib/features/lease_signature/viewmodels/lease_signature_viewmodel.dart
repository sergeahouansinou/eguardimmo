import '../../../core/services/api_client.dart';
import '../../../core/state/async_view_model.dart';
import '../models/lease_signature.dart';
import '../services/lease_signature_service.dart';

/// Maquette 36 : signer le bail. Sans identifiant, charge le document à
/// signer le plus ancien. Le cadre de signature et la case d'accord restent
/// locaux ; la date, le nom signé et l'empreinte viennent du serveur.
class LeaseSignatureViewModel(
  final LeaseSignatureService _service, {
  final String? signatureId,
  super.logger,
}) extends AsyncViewModel<SignatureDesk> {
  static const padMissing = 'Apposez votre signature dans le cadre.';
  static const agreeMissing = 'Cochez la case pour confirmer votre accord.';

  bool _padSigned = false;
  bool _agreed = false;
  bool _attempted = false;
  bool _submitting = false;
  bool _documentRead = false;
  Future<DownloadedFile>? _document;
  String? _documentOf;

  bool get padSigned => _padSigned;
  bool get agreed => _agreed;
  bool get submitting => _submitting;

  /// Le serveur n'accepte la signature qu'après une lecture du PDF par ce compte.
  bool get documentRead => _documentRead;

  LeaseSignature? get signature => state.dataOrNull?.signature;

  String? get formError {
    if (!_attempted) return null;
    if (!_padSigned) return padMissing;
    if (!_agreed) return agreeMissing;
    return null;
  }

  @override
  Future<SignatureDesk> fetch() async {
    final id = signatureId;
    final found = id == null
        ? await _service.oldestPending()
        : await _service.detail(id);
    if (found?.id != _documentOf) {
      _document = null;
      _documentRead = false;
    }
    return SignatureDesk(found);
  }

  @override
  void resetForKeyChange() {
    _padSigned = false;
    _agreed = false;
    _attempted = false;
    _submitting = false;
    _documentRead = false;
    _document = null;
    _documentOf = null;
  }

  /// Le PDF figé, chargé une fois par document.
  Future<DownloadedFile> get document {
    final current = signature;
    if (current == null) {
      throw StateError('Aucun document à signer à charger.');
    }
    _documentOf = current.id;
    return _document ??= _read(current.id);
  }

  /// Le PDF pour la visionneuse plein écran : une relecture à chaque essai.
  Future<DownloadedFile> openDocument() {
    final current = signature;
    if (current == null) {
      throw StateError('Aucun document à ouvrir.');
    }
    return _service.document(current.id);
  }

  Future<DownloadedFile> _read(String id) async {
    final file = await _service.document(id);
    if (_documentOf == id) {
      _documentRead = true;
      notifySafely();
    }
    return file;
  }

  void reloadDocument() {
    _document = null;
    _documentRead = false;
    notifySafely();
  }

  void placeSignature() {
    _padSigned = true;
    notifySafely();
  }

  void clearSignature() {
    _padSigned = false;
    notifySafely();
  }

  void toggleAgreement() {
    _agreed = !_agreed;
    notifySafely();
  }

  /// Valide le formulaire : false (avec [formError]) tant que le cadre est
  /// vide ou la case décochée.
  bool validate() {
    _attempted = true;
    notifySafely();
    return _padSigned && _agreed;
  }

  void backToDocument() {
    _attempted = false;
    notifySafely();
  }

  Future<LeaseSignature> sign() async {
    final current = _requireOpen();
    return _decide(
      () => _service.sign(current.id, documentSha256: current.document.sha256),
    );
  }

  Future<LeaseSignature> refuse(RefusalReason reason, String note) {
    final current = _requireOpen();
    return _decide(
      () => _service.refuse(current.id, reason: reason, note: note.trim()),
    );
  }

  LeaseSignature _requireOpen() {
    final current = signature;
    if (current == null || !current.isOpen || _submitting) {
      throw StateError('Aucun document ouvert à signer.');
    }
    return current;
  }

  Future<LeaseSignature> _decide(Future<LeaseSignature> Function() call) async {
    _submitting = true;
    notifySafely();
    try {
      final decided = await call();
      replaceData(SignatureDesk(decided));
      return decided;
    } finally {
      _submitting = false;
      notifySafely();
    }
  }
}
