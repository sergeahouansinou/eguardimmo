import 'dart:typed_data';
import 'dart:ui' as ui;

import '../../../../core/services/file_rejected_exception.dart';
import '../../../../core/utils/image_header.dart';
import 'pdf_image.dart';

/// Prépare les images saisies sur l'appareil pour le PDF : un JPEG est repris
/// tel quel, tout autre format est décodé puis recompressé en pixels RGB.
abstract final class PdfImages() {
  static const _rasterMaxSide = 1400;

  static Future<PdfImage> fromPhoto(Uint8List bytes) async {
    final header = ImageHeaders.parse(bytes);
    if (header == null || !ImageHeaders.displayable(bytes)) {
      throw const FileRejectedException(FileRejectedException.unreadableImage);
    }
    if (header.format == ImageFormat.jpeg) {
      final components = jpegComponents(bytes);
      if (components == 1 || components == 3) {
        return PdfImage.jpeg(
          bytes: bytes,
          width: header.width,
          height: header.height,
          components: components!,
        );
      }
    }
    final longest = header.width > header.height ? header.width : header.height;
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: longest > _rasterMaxSide && header.width >= header.height
          ? _rasterMaxSide
          : null,
      targetHeight: longest > _rasterMaxSide && header.height > header.width
          ? _rasterMaxSide
          : null,
    );
    try {
      final frame = await codec.getNextFrame();
      return await fromImage(frame.image);
    } finally {
      codec.dispose();
    }
  }

  static Future<PdfImage> fromImage(ui.Image image) async {
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data == null) {
        throw const FileRejectedException(
          FileRejectedException.unreadableImage,
        );
      }
      return PdfImage.rgba(
        rgba: data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        width: image.width,
        height: image.height,
      );
    } finally {
      image.dispose();
    }
  }

  static int? jpegComponents(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    var offset = 2;
    while (offset + 4 <= bytes.length) {
      if (bytes[offset] != 0xFF) return null;
      final marker = bytes[offset + 1];
      if (marker == 0xFF) {
        offset++;
        continue;
      }
      if (marker == 0xD8 || (marker >= 0xD0 && marker <= 0xD7) || marker == 1) {
        offset += 2;
        continue;
      }
      final length = data.getUint16(offset + 2);
      final isFrame =
          marker >= 0xC0 &&
          marker <= 0xCF &&
          marker != 0xC4 &&
          marker != 0xC8 &&
          marker != 0xCC;
      if (isFrame) {
        return offset + 9 < bytes.length ? bytes[offset + 9] : null;
      }
      if (marker == 0xDA || length < 2) return null;
      offset += 2 + length;
    }
    return null;
  }
}
