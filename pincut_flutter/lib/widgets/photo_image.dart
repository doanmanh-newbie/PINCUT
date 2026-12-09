import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Kho ảnh trong bộ nhớ cho ảnh chụp từ camera / thư viện (khoá "mem://...").
class PhotoStore {
  static final Map<String, Uint8List> _bytes = {};
  static int _counter = 0;

  static String put(Uint8List data) {
    final key = 'mem://${DateTime.now().microsecondsSinceEpoch}-${_counter++}';
    _bytes[key] = data;
    return key;
  }

  static Uint8List? get(String key) => _bytes[key];
}

/// Trả về ImageProvider cho đường dẫn ảnh (asset hoặc ảnh trong bộ nhớ).
ImageProvider photoProvider(String src) {
  if (src.startsWith('mem://')) {
    final data = PhotoStore.get(src);
    if (data != null) return MemoryImage(data);
    return const AssetImage('assets/images/booth-cream-solo.png');
  }
  // Ảnh trên Supabase Storage (URL ký tạm thời)
  if (src.startsWith('http://') || src.startsWith('https://')) return NetworkImage(src);
  return AssetImage(src);
}

/// Widget ảnh dùng chung, hỗ trợ bộ lọc màu.
class PhotoImage extends StatelessWidget {
  final String src;
  final BoxFit fit;
  final ColorFilter? filter;
  final double? width;
  final double? height;
  final bool flipX;

  const PhotoImage(this.src, {super.key, this.fit = BoxFit.cover, this.filter, this.width, this.height, this.flipX = false});

  @override
  Widget build(BuildContext context) {
    Widget img = Image(
      image: photoProvider(src),
      fit: fit,
      width: width,
      height: height,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) => Container(color: const Color(0xFF27272A)),
    );
    if (filter != null) img = ColorFiltered(colorFilter: filter!, child: img);
    if (flipX) img = Transform.flip(flipX: true, child: img);
    return img;
  }
}
