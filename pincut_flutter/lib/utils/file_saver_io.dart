import 'package:flutter/foundation.dart';
import 'package:gal/gal.dart';

/// Android / iOS / desktop: lưu vào thư viện ảnh (album "PINCUT").
Future<bool> saveImageFile(Uint8List bytes, String fileName, String mimeType) async {
  try {
    if (!await Gal.hasPermission(toAlbum: true)) {
      final granted = await Gal.requestPermission(toAlbum: true);
      if (!granted) return false;
    }
    final name = fileName.contains('.') ? fileName.substring(0, fileName.lastIndexOf('.')) : fileName;
    await Gal.putImageBytes(bytes, name: name, album: 'PINCUT');
    return true;
  } catch (e) {
    debugPrint('saveImageFile error: $e');
    return false;
  }
}
