import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

class const _Entry({
  required final int method,
  required final int compressedSize,
  required final int size,
  required final int offset,
}) {}

class _Capped(final int limit) extends ByteConversionSinkBase {
  final BytesBuilder bytes = BytesBuilder(copy: false);

  @override
  void add(List<int> chunk) {
    bytes.add(chunk);
    if (bytes.length > limit) {
      throw const FormatException(
        'Le fichier décompressé est trop volumineux.',
      );
    }
  }

  @override
  void close() {}
}

/// Lecture seule d'une archive ZIP en mémoire (XLSX). Pas de Zip64, pas de
/// chiffrement ; nombre d'entrées et taille décompressée plafonnés.
class ZipEntries._(final Uint8List _bytes, final Map<String, _Entry> _entries) {
  static const maxEntries = 2000;
  static const maxEntryBytes = 20 * 1024 * 1024;
  static const _invalid = FormatException(
    'Ce fichier n’est pas un classeur XLSX valide.',
  );

  int _budget = 3 * maxEntryBytes;

  factory ZipEntries.open(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    final end = _findEnd(bytes, data);
    final count = data.getUint16(end + 10, Endian.little);
    final directorySize = data.getUint32(end + 12, Endian.little);
    var cursor = data.getUint32(end + 16, Endian.little);
    if (count > maxEntries ||
        count == 0xFFFF ||
        directorySize == 0xFFFFFFFF ||
        cursor == 0xFFFFFFFF ||
        cursor + directorySize > bytes.length) {
      throw _invalid;
    }
    final entries = <String, _Entry>{};
    for (var i = 0; i < count; i++) {
      if (cursor + 46 > bytes.length ||
          data.getUint32(cursor, Endian.little) != 0x02014b50) {
        throw _invalid;
      }
      final nameLength = data.getUint16(cursor + 28, Endian.little);
      final extraLength = data.getUint16(cursor + 30, Endian.little);
      final commentLength = data.getUint16(cursor + 32, Endian.little);
      if (cursor + 46 + nameLength > bytes.length) throw _invalid;
      final name = utf8.decode(
        bytes.sublist(cursor + 46, cursor + 46 + nameLength),
        allowMalformed: true,
      );
      entries[name] = _Entry(
        method: data.getUint16(cursor + 10, Endian.little),
        compressedSize: data.getUint32(cursor + 20, Endian.little),
        size: data.getUint32(cursor + 24, Endian.little),
        offset: data.getUint32(cursor + 42, Endian.little),
      );
      cursor += 46 + nameLength + extraLength + commentLength;
    }
    return ZipEntries._(bytes, entries);
  }

  static int _findEnd(Uint8List bytes, ByteData data) {
    final lowest = bytes.length - 22 - 0xFFFF;
    for (var i = bytes.length - 22; i >= 0 && i >= lowest; i--) {
      if (data.getUint32(i, Endian.little) == 0x06054b50) return i;
    }
    throw _invalid;
  }

  bool has(String name) => _entries.containsKey(name);

  String text(String name) => utf8.decode(read(name), allowMalformed: true);

  Uint8List read(String name) {
    final entry = _entries[name];
    if (entry == null) throw _invalid;
    if (entry.size > maxEntryBytes || entry.size > _budget) {
      throw const FormatException(
        'Le fichier décompressé est trop volumineux.',
      );
    }
    final data = ByteData.sublistView(_bytes);
    final at = entry.offset;
    if (at + 30 > _bytes.length ||
        data.getUint32(at, Endian.little) != 0x04034b50) {
      throw _invalid;
    }
    final start =
        at +
        30 +
        data.getUint16(at + 26, Endian.little) +
        data.getUint16(at + 28, Endian.little);
    final end = start + entry.compressedSize;
    if (end > _bytes.length) throw _invalid;
    final raw = Uint8List.sublistView(_bytes, start, end);
    final result = switch (entry.method) {
      0 => raw,
      8 => _inflate(raw),
      _ => throw _invalid,
    };
    _budget -= result.length;
    return result;
  }

  static Uint8List _inflate(Uint8List raw) {
    final sink = _Capped(maxEntryBytes);
    try {
      ZLibDecoder(raw: true).startChunkedConversion(sink)
        ..add(raw)
        ..close();
    } on FormatException catch (error) {
      if (error.message.startsWith('Le fichier')) rethrow;
      throw _invalid;
    } on FileSystemException {
      throw _invalid;
    }
    return sink.bytes.takeBytes();
  }
}
