import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';

import '../../../../core/services/api_client.dart';
import '../../../../core/services/file_rejected_exception.dart';
import '../../../../core/services/picker_copies.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/mandate_documents.dart';

typedef PickedFile = ({Uint8List bytes, String name});

/// Choix d'un fichier à déposer pour un mandat : type et taille sont contrôlés
/// avant l'envoi, le serveur revérifie le contenu réel.
class const MandateFilePicker() {
  static MandateFilePicker instance = const MandateFilePicker();

  static const maxBytes = 10 * 1024 * 1024;
  static const extensions = ['pdf', 'jpg', 'jpeg', 'png', 'webp'];

  Future<PickedFile?> pick() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: extensions,
    );
    if (file == null) return null;
    try {
      return await check(file.name, await file.length(), file.readAsBytes);
    } finally {
      await PickerCopies.instance.release([file.path]);
    }
  }

  static Future<PickedFile> check(
    String name,
    int? size,
    Future<Uint8List> Function() read,
  ) async {
    final extension = name.contains('.')
        ? name.split('.').last.toLowerCase()
        : '';
    if (!extensions.contains(extension)) {
      throw const FileRejectedException(
        'Format non accepté : PDF, JPEG, PNG ou WebP uniquement.',
      );
    }
    if (size != null && size > maxBytes) {
      throw const FileRejectedException(
        'Fichier trop volumineux : 10 Mo au maximum.',
      );
    }
    final bytes = await read();
    if (bytes.length > maxBytes) {
      throw const FileRejectedException(
        'Fichier trop volumineux : 10 Mo au maximum.',
      );
    }
    return (bytes: bytes, name: name);
  }
}

/// Pièces rattachées à un mandat dans la bibliothèque de documents.
class const MandateFilesService(final ApiClient _api) {
  Future<List<LibraryFile>> library(String organization, String mandateId) =>
      CursorPages.collect(
        (cursor) async => CursorPages.parse(
          await _api.get(
            '${_org(organization)}/documents/library',
            query: {
              'subject_type': 'mandate',
              'subject_id': PathIds.uuid(mandateId),
              'per_page': CursorPages.pageSize,
              'cursor': ?cursor,
            },
          ),
          'bibliothèque',
          LibraryFile.fromJson,
        ),
      );

  Future<UploadedFile> upload(
    String organization,
    String mandateId,
    PickedFile file,
  ) async => UploadedFile.fromJson(
    Json.data(
      await _api.post(
        '${_org(organization)}/documents/files',
        body: FormData.fromMap({
          'file': MultipartFile.fromBytes(file.bytes, filename: file.name),
          'category': 'supporting',
          'subject_type': 'mandate',
          'subject_id': PathIds.uuid(mandateId),
        }),
      ),
      'fichier déposé',
    ),
  );

  /// Dépose une pièce dans la bibliothèque du mandat : elle y reste, non
  /// partagée, jusqu'à ce que l'agence la partage avec le mandant.
  Future<void> fileToLibrary(
    String organization,
    String mandateId,
    PickedFile file,
  ) async {
    await _api.post(
      '${_org(organization)}/documents/library',
      body: FormData.fromMap({
        'file': MultipartFile.fromBytes(file.bytes, filename: file.name),
        'kind': 'other',
        'subject_type': 'mandate',
        'subject_id': PathIds.uuid(mandateId),
      }),
    );
  }

  Future<DownloadedFile> download(
    String organization,
    String fileId,
  ) => _api.fetchFile(
    '${_org(organization)}/documents/files/${PathIds.uuid(fileId)}/download',
    allowedContentTypes: ApiClient.attachmentContentTypes,
  );

  String _org(String organization) => '/org/${PathIds.segment(organization)}';
}
