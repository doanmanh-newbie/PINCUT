import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

/// Web: tạo Blob và kích hoạt tải xuống qua thẻ <a download>.
Future<bool> saveImageFile(Uint8List bytes, String fileName, String mimeType) async {
  try {
    final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: mimeType));
    final url = web.URL.createObjectURL(blob);
    final anchor = web.HTMLAnchorElement()
      ..href = url
      ..download = fileName
      ..style.display = 'none';
    web.document.body?.append(anchor);
    anchor.click();
    anchor.remove();
    Future.delayed(const Duration(seconds: 4), () => web.URL.revokeObjectURL(url));
    return true;
  } catch (e) {
    debugPrint('saveImageFile (web) error: $e');
    return false;
  }
}
