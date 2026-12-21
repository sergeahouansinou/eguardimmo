import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/services/api_client.dart';
import '../../../../core/utils/image_header.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/unit_photo.dart';

class const UnitPhotosService(final ApiClient _api) {
  Future<List<UnitPhoto>> photos(String organization, String unitId) async => [
    for (final entry in Json.dataList(
      await _api.get(_base(organization, unitId)),
      'photos',
    ))
      UnitPhoto.fromJson(Json.object(entry, 'photo')),
  ];

  Future<UnitPhoto> upload(
    String organization,
    String unitId, {
    required Uint8List bytes,
    required ImageFormat format,
    String? caption,
  }) async => UnitPhoto.fromJson(
    Json.data(
      await _api.post(
        _base(organization, unitId),
        body: FormData.fromMap({
          'photo': MultipartFile.fromBytes(
            bytes,
            filename: 'photo.${format.name}',
            contentType: DioMediaType.parse(format.mimeType),
          ),
          if (caption != null && caption.trim().isNotEmpty)
            'caption': caption.trim(),
        }),
      ),
      'photo',
    ),
  );

  Future<UnitPhoto> setCaption(
    String organization,
    String unitId,
    String photoId,
    String? caption,
  ) => _patch(organization, unitId, photoId, {
    'caption': caption == null || caption.trim().isEmpty
        ? null
        : caption.trim(),
  });

  Future<UnitPhoto> setCover(
    String organization,
    String unitId,
    String photoId,
  ) => _patch(organization, unitId, photoId, {'is_cover': true});

  Future<void> reorder(
    String organization,
    String unitId,
    List<String> photoIds,
  ) async {
    await _api.post(
      '${_base(organization, unitId)}/reorder',
      body: {
        'photo_ids': [for (final id in photoIds) PathIds.uuid(id)],
      },
    );
  }

  Future<void> delete(
    String organization,
    String unitId,
    String photoId,
  ) async {
    await _api.delete(
      '${_base(organization, unitId)}/${PathIds.uuid(photoId)}',
    );
  }

  Future<UnitPhoto> _patch(
    String organization,
    String unitId,
    String photoId,
    Map<String, Object?> body,
  ) async => UnitPhoto.fromJson(
    Json.data(
      await _api.patch(
        '${_base(organization, unitId)}/${PathIds.uuid(photoId)}',
        body: body,
      ),
      'photo',
    ),
  );

  String _base(String organization, String unitId) =>
      '/org/${PathIds.segment(organization)}/units/${PathIds.uuid(unitId)}/photos';
}
