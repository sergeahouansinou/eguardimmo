import 'dart:io';
import 'dart:typed_data';

/// Image prête à être incluse dans un PDF : un JPEG repris tel quel
/// (DCTDecode) ou des pixels RGB 8 bits compressés (FlateDecode).
class const PdfImage({
  required final int width,
  required final int height,
  required final Uint8List data,
  required final bool isJpeg,
  required final int components,
}) {
  factory PdfImage.jpeg({
    required Uint8List bytes,
    required int width,
    required int height,
    required int components,
  }) {
    if (components != 1 && components != 3) {
      throw const FormatException('JPEG : composantes non prises en charge');
    }
    return PdfImage(
      width: width,
      height: height,
      data: bytes,
      isJpeg: true,
      components: components,
    );
  }

  factory PdfImage.rgb({
    required Uint8List rgb,
    required int width,
    required int height,
  }) {
    if (rgb.length != width * height * 3) {
      throw const FormatException('Pixels RGB : taille incohérente');
    }
    return PdfImage(
      width: width,
      height: height,
      data: Uint8List.fromList(ZLibCodec().encode(rgb)),
      isJpeg: false,
      components: 3,
    );
  }

  factory PdfImage.rgba({
    required Uint8List rgba,
    required int width,
    required int height,
  }) {
    final rgb = Uint8List(width * height * 3);
    for (var i = 0, o = 0; i < rgba.length; i += 4) {
      final alpha = rgba[i + 3];
      for (var c = 0; c < 3; c++) {
        rgb[o++] = ((rgba[i + c] * alpha) + (255 * (255 - alpha))) ~/ 255;
      }
    }
    return PdfImage.rgb(rgb: rgb, width: width, height: height);
  }

  String get colorSpace => components == 1 ? '/DeviceGray' : '/DeviceRGB';

  String get filter => isJpeg ? '/DCTDecode' : '/FlateDecode';

  double get ratio => width / height;
}
