import 'package:flutter/foundation.dart';

import '../../../../core/services/app_logger.dart';
import '../../../../core/services/file_rejected_exception.dart';
import '../capture/capture_models.dart';
import '../capture/inspection_report_pdf.dart';
import '../services/agency_inspections_service.dart';

/// Saisie de l'état des lieux sur l'appareil : éléments par pièce, photos,
/// signatures ou refus motivés. Rien n'est envoyé au serveur avant la
/// génération du PDF ; il ne conserve ni pièces, ni photos, ni images de
/// signature, seulement ce PDF et les signataires déclarés.
class InspectionCaptureViewModel(
  final List<CaptureSignature> _initialSignatures, {
  final AppLogger _logger = const AppLogger(),
}) extends ChangeNotifier {
  static const maxPhotoBytes = 7 * 1024 * 1024;

  final List<CaptureElement> _elements = [];
  late final List<CaptureSignature> _signatures = List.of(_initialSignatures);
  String _note = '';
  bool _generating = false;
  String? _error;
  int _sequence = 0;
  bool _disposed = false;

  List<CaptureElement> get elements => List.unmodifiable(_elements);
  List<CaptureSignature> get signatures => List.unmodifiable(_signatures);
  String get note => _note;
  bool get generating => _generating;
  String? get error => _error;

  List<String> get areas {
    final seen = <String>[];
    for (final element in _elements) {
      if (!seen.contains(element.area)) seen.add(element.area);
    }
    return seen;
  }

  int get photoBytes => _elements.fold(
    0,
    (sum, element) =>
        sum +
        element.photos.fold(0, (inner, photo) => inner + photo.bytes.length),
  );

  int get photoCount =>
      _elements.fold(0, (sum, element) => sum + element.photos.length);

  int get defectCount =>
      _elements.where((element) => element.condition.defect).length;

  bool get everyoneDecided => _signatures.every((s) => s.decided);

  bool get canGenerate => !_generating && _elements.isNotEmpty;

  /// Dernier nombre d'octets de photos qu'on peut encore ajouter.
  int get photoRoom => maxPhotoBytes - photoBytes;

  String nextId() => 'element-${_sequence++}';

  void setNote(String value) {
    _note = value;
    notifyListeners();
  }

  void saveElement(CaptureElement element) {
    final index = _elements.indexWhere((e) => e.id == element.id);
    if (index < 0) {
      _elements.add(element);
    } else {
      _elements[index] = element;
    }
    _error = null;
    notifyListeners();
  }

  void removeElement(String id) {
    _elements.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  void setSignature(int index, CaptureSignature signature) {
    _signatures[index] = signature;
    _error = null;
    notifyListeners();
  }

  void addSignatory({required String name, required String capacity}) {
    _signatures.add(CaptureSignature(name: name, capacity: capacity));
    notifyListeners();
  }

  void removeSignature(int index) {
    _signatures.removeAt(index);
    notifyListeners();
  }

  void resetSignature(int index) {
    final old = _signatures[index];
    _signatures[index] = CaptureSignature(
      name: old.name,
      capacity: old.capacity,
    );
    notifyListeners();
  }

  Future<CaptureResult?> generate(CaptureHeader header) async {
    if (!canGenerate) return null;
    _generating = true;
    _error = null;
    notifyListeners();
    try {
      final bytes = await InspectionReportPdf.build(
        CaptureReport(
          header: header,
          elements: elements,
          signatures: signatures,
          note: _note,
        ),
      );
      if (bytes.length > AgencyInspectionsService.maxPdfBytes) {
        _error =
            'Le rapport dépasse 10 Mo : retirez des photos puis recommencez.';
        return null;
      }
      return CaptureResult(
        pdf: bytes,
        fileName:
            'etat-des-lieux-${header.kind.key}-${header.performedOn.year}${header.performedOn.month.toString().padLeft(2, '0')}${header.performedOn.day.toString().padLeft(2, '0')}.pdf',
        signatories: [
          for (final signature in _signatures) ?signature.toSignatory(),
        ],
      );
    } on FileRejectedException catch (failure) {
      _error = 'Une photo est illisible : ${failure.message}';
      return null;
    } on Exception catch (failure, stack) {
      _logger.error(
        'Rédaction du PDF impossible',
        error: failure,
        stack: stack,
      );
      _error = 'Le PDF n’a pas pu être rédigé. Réessayez.';
      return null;
    } finally {
      _generating = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
