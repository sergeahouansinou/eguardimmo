import 'package:file_picker/file_picker.dart';

import '../../../../core/services/file_rejected_exception.dart';
import '../../../../core/utils/formatters.dart';
import '../models/inspection_commands.dart';
import 'agency_inspections_service.dart';

typedef PlatformPdfPick = Future<PlatformFile?> Function();

/// Choix d'un PDF existant (état des lieux réalisé hors application). La
/// taille est contrôlée avant la lecture, le contenu par ses premiers octets :
/// le serveur revérifie le type réel du fichier.
class InspectionPdfPicker({final PlatformPdfPick? pick}) {
  Future<InspectionPdf?> pickPdf() async {
    final file = await (pick ?? _system)();
    if (file == null) return null;
    final size = await file.length();
    if (size != null && size > AgencyInspectionsService.maxPdfBytes) {
      throw FileRejectedException(
        'Ce fichier fait ${Formatters.fileSize(size)} : le maximum est 10 Mo.',
      );
    }
    final bytes = await file.readAsBytes();
    if (bytes.length > AgencyInspectionsService.maxPdfBytes) {
      throw const FileRejectedException(
        'Ce fichier dépasse 10 Mo : le maximum est 10 Mo.',
      );
    }
    if (bytes.length < 5 || String.fromCharCodes(bytes.take(5)) != '%PDF-') {
      throw const FileRejectedException(
        'Ce fichier n’est pas un PDF : choisissez un document au format PDF.',
      );
    }
    return InspectionPdf(bytes: bytes, name: _safeName(file.name));
  }

  static String _safeName(String name) {
    final cleaned = name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    if (cleaned.isEmpty) return 'etat-des-lieux.pdf';
    return cleaned.toLowerCase().endsWith('.pdf') ? cleaned : '$cleaned.pdf';
  }

  static Future<PlatformFile?> _system() => FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: const ['pdf'],
  );
}
