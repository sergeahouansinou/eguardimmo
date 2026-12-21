import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../services/file_rejected_exception.dart';

class const PdfFile({
  required final String path,
  required final int pageCount,
  required final List<Size> pageSizes,
}) {}

/// Rend les pages d'un PDF en images grâce au moteur du système (PDFKit sur
/// iOS, `PdfRenderer` sur Android) : aucune dépendance Flutter, aucun envoi
/// du document hors de l'appareil. Le PDF est déposé dans le dossier
/// temporaire privé le temps de la lecture, puis effacé par [close].
class PdfRenderer({
  final MethodChannel _channel = const MethodChannel(channelName),
  final Future<Directory> Function() _temporaryDirectory =
      getTemporaryDirectory,
}) {
  static const channelName = 'eguardimmo/pdf';
  static const folderName = 'apercus_pdf';
  static const maxPdfBytes = 25 * 1024 * 1024;
  static const locked = 'Ce document est protégé par un mot de passe.';
  static const unreadable = 'Ce PDF ne peut pas être affiché.';
  static final Random _random = Random.secure();

  static bool looksLikePdf(Uint8List bytes) =>
      bytes.length > 8 &&
      bytes[0] == 0x25 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x44 &&
      bytes[3] == 0x46;

  Future<PdfFile> open(Uint8List bytes) async {
    if (!looksLikePdf(bytes) || bytes.length > maxPdfBytes) {
      throw const FileRejectedException(unreadable);
    }
    final root = Directory('${(await _temporaryDirectory()).path}/$folderName');
    await root.create(recursive: true);
    final file = File('${root.path}/${_token()}.pdf');
    await file.writeAsBytes(bytes, flush: true);
    try {
      final info = await _call<Map<Object?, Object?>>('info', {
        'path': file.path,
      });
      final sizes = info['sizes'];
      final count = info['pages'];
      if (count is! int || count < 1 || sizes is! List<Object?>) {
        throw const FileRejectedException(unreadable);
      }
      return PdfFile(
        path: file.path,
        pageCount: count,
        pageSizes: [
          for (final size in sizes)
            if (size is List<Object?> && size.length == 2)
              Size((size[0]! as num).toDouble(), (size[1]! as num).toDouble()),
        ],
      );
    } on Object {
      await _delete(file);
      rethrow;
    }
  }

  Future<Uint8List> renderPage(PdfFile pdf, int page, {required int width}) =>
      _call<Uint8List>('render', {
        'path': pdf.path,
        'page': page,
        'width': width,
      });

  Future<void> close(PdfFile pdf) => _delete(File(pdf.path));

  /// Efface les copies laissées par une lecture interrompue.
  Future<void> purge() async {
    final root = Directory('${(await _temporaryDirectory()).path}/$folderName');
    if (root.existsSync()) await root.delete(recursive: true);
  }

  Future<T> _call<T>(String method, Map<String, Object?> arguments) async {
    try {
      final result = await _channel.invokeMethod<T>(method, arguments);
      if (result == null) throw const FileRejectedException(unreadable);
      return result;
    } on PlatformException catch (error) {
      throw FileRejectedException(error.code == 'locked' ? locked : unreadable);
    } on MissingPluginException {
      throw const FileRejectedException(unreadable);
    }
  }

  Future<void> _delete(File file) async {
    try {
      if (file.existsSync()) await file.delete();
    } on FileSystemException {
      return;
    }
  }

  static String _token() => List.generate(
    16,
    (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}
