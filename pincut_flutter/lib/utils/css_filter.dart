import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Mô phỏng chuỗi CSS filter (contrast, saturate, sepia, brightness, grayscale,
/// hue-rotate) bằng ColorFilter.matrix — dùng cho bộ lọc màu film.
sealed class CssOp {
  const CssOp();
}

class Contrast extends CssOp {
  final double v;
  const Contrast(this.v);
}

class Saturate extends CssOp {
  final double v;
  const Saturate(this.v);
}

class Sepia extends CssOp {
  final double v;
  const Sepia(this.v);
}

class Brightness extends CssOp {
  final double v;
  const Brightness(this.v);
}

class Grayscale extends CssOp {
  final double v;
  const Grayscale(this.v);
}

class HueRotate extends CssOp {
  final double deg;
  const HueRotate(this.deg);
}

List<double> _identity() => [
      1, 0, 0, 0, 0, //
      0, 1, 0, 0, 0,
      0, 0, 1, 0, 0,
      0, 0, 0, 1, 0,
    ];

List<double> _rgb(List<double> m3, [double offset = 0]) => [
      m3[0], m3[1], m3[2], 0, offset, //
      m3[3], m3[4], m3[5], 0, offset,
      m3[6], m3[7], m3[8], 0, offset,
      0, 0, 0, 1, 0,
    ];

List<double> _saturate(double s) => [
      0.213 + 0.787 * s, 0.715 - 0.715 * s, 0.072 - 0.072 * s, //
      0.213 - 0.213 * s, 0.715 + 0.285 * s, 0.072 - 0.072 * s,
      0.213 - 0.213 * s, 0.715 - 0.715 * s, 0.072 + 0.928 * s,
    ];

List<double> _opMatrix(CssOp op) {
  switch (op) {
    case Brightness(:final v):
      return _rgb([v, 0, 0, 0, v, 0, 0, 0, v]);
    case Contrast(:final v):
      return _rgb([v, 0, 0, 0, v, 0, 0, 0, v], (0.5 - 0.5 * v) * 255);
    case Saturate(:final v):
      return _rgb(_saturate(v));
    case Grayscale(:final v):
      return _rgb(_saturate(1 - v.clamp(0.0, 1.0)));
    case Sepia(:final v):
      final a = 1 - v.clamp(0.0, 1.0);
      return _rgb([
        0.393 + 0.607 * a, 0.769 - 0.769 * a, 0.189 - 0.189 * a, //
        0.349 - 0.349 * a, 0.686 + 0.314 * a, 0.168 - 0.168 * a,
        0.272 - 0.272 * a, 0.534 - 0.534 * a, 0.131 + 0.869 * a,
      ]);
    case HueRotate(:final deg):
      final r = deg * math.pi / 180;
      final c = math.cos(r), s = math.sin(r);
      return _rgb([
        0.213 + c * 0.787 - s * 0.213, 0.715 - c * 0.715 - s * 0.715, 0.072 - c * 0.072 + s * 0.928, //
        0.213 - c * 0.213 + s * 0.143, 0.715 + c * 0.285 + s * 0.140, 0.072 - c * 0.072 - s * 0.283,
        0.213 - c * 0.213 - s * 0.787, 0.715 - c * 0.715 + s * 0.715, 0.072 + c * 0.928 + s * 0.072,
      ]);
  }
}

/// a ∘ b : áp dụng b trước rồi tới a (ma trận 4x5 coi như 5x5 affine).
List<double> _mul(List<double> a, List<double> b) {
  final out = List<double>.filled(20, 0);
  for (var r = 0; r < 4; r++) {
    for (var c = 0; c < 5; c++) {
      var sum = 0.0;
      for (var k = 0; k < 4; k++) {
        sum += a[r * 5 + k] * b[k * 5 + c];
      }
      if (c == 4) sum += a[r * 5 + 4];
      out[r * 5 + c] = sum;
    }
  }
  return out;
}

final Map<List<CssOp>, ColorFilter> _cache = Map.identity();

/// Ma trận màu 4x5 (offset theo thang 0..255) của chuỗi phép lọc.
List<double> cssMatrix(List<CssOp> ops) {
  var m = _identity();
  for (final op in ops) {
    m = _mul(_opMatrix(op), m);
  }
  return m;
}

/// Tạo ColorFilter từ chuỗi phép lọc (áp dụng theo thứ tự trái → phải như CSS).
ColorFilter cssFilter(List<CssOp> ops) {
  return _cache.putIfAbsent(ops, () => ColorFilter.matrix(cssMatrix(ops)));
}
