import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:image/image.dart' as img;

import '../data/booth_presets.dart';
import '../models/booth.dart';
import '../utils/css_filter.dart';
import '../widgets/photo_image.dart';
import 'file_saver.dart';

/// Xuất dải ảnh thành PNG từ widget đang hiển thị (bọc trong RepaintBoundary).
/// Bản thường có thêm dòng "PINCUT PHOTOBOOTH", bản VIP xuất độ phân giải cao, không watermark.
Future<bool> exportStripAsPng(GlobalKey boundaryKey, PhotoStrip strip, bool isVipUser) async {
  try {
    final boundary = boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return false;
    final pixelRatio = isVipUser ? 6.0 : 3.0;
    final image = await boundary.toImage(pixelRatio: pixelRatio);

    final pad = (14 * pixelRatio).roundToDouble();
    final footer = isVipUser ? 0.0 : (22 * pixelRatio).roundToDouble();
    final width = image.width + pad * 2;
    final height = image.height + pad * 2 + footer;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(Rect.fromLTWH(0, 0, width, height), Paint()..color = const Color(0xFFFAF3EB));
    canvas.drawImage(image, Offset(pad, pad), Paint());

    if (!isVipUser) {
      final tp = TextPainter(
        text: TextSpan(
          text: 'PINCUT PHOTOBOOTH',
          style: TextStyle(
            fontSize: 11 * pixelRatio,
            fontWeight: FontWeight.w700,
            letterSpacing: 2 * pixelRatio,
            color: const Color(0x801A1A1A),
            fontFamily: 'monospace',
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset((width - tp.width) / 2, height - footer - pad / 2 + (footer - tp.height) / 2));
    }

    final out = await recorder.endRecording().toImage(width.round(), height.round());
    final data = await out.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) return false;
    return await saveImageFile(
      data.buffer.asUint8List(),
      'pincut-${strip.layout.name}-${DateTime.now().millisecondsSinceEpoch}.png',
      'image/png',
    );
  } catch (e) {
    debugPrint('exportStripAsPng error: $e');
    return false;
  }
}

Future<Uint8List?> _loadPhotoBytes(String src) async {
  if (src.startsWith('mem://')) return PhotoStore.get(src);
  try {
    final data = await rootBundle.load(src);
    return data.buffer.asUint8List();
  } catch (_) {
    return null;
  }
}

class _GifJob {
  final List<Uint8List> frames;
  final List<double> matrix;
  final bool landscape;
  final int bg;
  final int text;
  final String label;
  _GifJob(this.frames, this.matrix, this.landscape, this.bg, this.text, this.label);
}

img.ColorRgb8 _rgb(int argb) => img.ColorRgb8((argb >> 16) & 0xFF, (argb >> 8) & 0xFF, argb & 0xFF);

/// Ghép các khung BTS thành ảnh động GIF (chạy trong isolate trên Android).
Uint8List _encodeBtsGif(_GifJob job) {
  final w = job.landscape ? 480 : 360;
  final h = job.landscape ? 400 : 520;
  final m = job.matrix;
  final areaW = w - 32;
  final areaH = h - 32 - 40;

  final decoded = <img.Image>[];
  for (final bytes in job.frames) {
    final src = img.decodeImage(bytes);
    if (src == null) continue;
    // Cắt phủ (cover) vào vùng ảnh
    final scaleW = areaW / src.width, scaleH = areaH / src.height;
    final scale = scaleW > scaleH ? scaleW : scaleH;
    final resized = img.copyResize(src,
        width: (src.width * scale).ceil(), height: (src.height * scale).ceil(), interpolation: img.Interpolation.average);
    final cropped = img.copyCrop(resized,
        x: (resized.width - areaW) ~/ 2, y: (resized.height - areaH) ~/ 2, width: areaW, height: areaH);
    // Áp bộ lọc màu film
    for (final p in cropped) {
      final r = p.r.toDouble(), g = p.g.toDouble(), b = p.b.toDouble();
      p
        ..r = (m[0] * r + m[1] * g + m[2] * b + m[4]).clamp(0, 255)
        ..g = (m[5] * r + m[6] * g + m[7] * b + m[9]).clamp(0, 255)
        ..b = (m[10] * r + m[11] * g + m[12] * b + m[14]).clamp(0, 255);
    }
    decoded.add(cropped);
  }
  if (decoded.isEmpty) return Uint8List(0);

  final cycles = decoded.length < 3 ? decoded.length * 3 : decoded.length * 2;
  img.Image? anim;
  for (var i = 0; i < cycles; i++) {
    final frame = img.Image(width: w, height: h);
    img.fill(frame, color: _rgb(job.bg));
    img.compositeImage(frame, decoded[i % decoded.length], dstX: 16, dstY: 16);
    img.drawString(frame, job.label, font: img.arial14, x: 16, y: h - 34, color: _rgb(job.text));
    // Thanh tiến độ nhỏ phía dưới khung ảnh
    final segW = areaW / decoded.length;
    for (var s = 0; s < decoded.length; s++) {
      img.fillRect(frame,
          x1: (16 + s * segW + 2).round(),
          y1: 16 + areaH - 8,
          x2: (16 + (s + 1) * segW - 2).round(),
          y2: 16 + areaH - 5,
          color: s == i % decoded.length ? img.ColorRgb8(255, 255, 255) : img.ColorRgb8(150, 150, 150));
    }
    frame.frameDuration = 340;
    if (anim == null) {
      anim = frame;
    } else {
      anim.addFrame(frame);
    }
  }
  return img.encodeGif(anim!, samplingFactor: 20);
}

/// Xuất video hậu trường (BTS) thành ảnh động GIF lặp vô hạn.
Future<bool> exportBtsVideoClip(PhotoStrip strip) async {
  try {
    final sources = strip.btsFrames.isNotEmpty ? strip.btsFrames : strip.photos;
    final frames = <Uint8List>[];
    for (final s in sources.take(12)) {
      final b = await _loadPhotoBytes(s);
      if (b != null) frames.add(b);
    }
    if (frames.isEmpty) return false;
    final frame = getFramePreset(strip.frame);
    final job = _GifJob(
      frames,
      cssMatrix(getFilterPreset(strip.filter).ops),
      strip.orientation == StripOrientation.landscape,
      frame.canvasBg.toARGB32(),
      frame.canvasText.toARGB32(),
      'PINCUT BTS - ${strip.dateStamp}',
    );
    final gif = await compute(_encodeBtsGif, job);
    if (gif.isEmpty) return false;
    return await saveImageFile(gif, 'pincut-bts-${DateTime.now().millisecondsSinceEpoch}.gif', 'image/gif');
  } catch (e) {
    debugPrint('exportBtsVideoClip error: $e');
    return false;
  }
}
