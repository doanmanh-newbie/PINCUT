import 'package:flutter/material.dart';

import '../models/booth.dart';

/// Nền chấm bi (neo-backdrop, wall-plaster, wall-midnight...)
class DotPatternPainter extends CustomPainter {
  final Color dot;
  final double radius;
  final double spacing;
  final Offset offset;

  const DotPatternPainter({required this.dot, required this.radius, required this.spacing, this.offset = Offset.zero});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = dot;
    for (var y = offset.dy + spacing / 2; y < size.height + spacing; y += spacing) {
      for (var x = offset.dx + spacing / 2; x < size.width + spacing; x += spacing) {
        canvas.drawCircle(Offset(x, y), radius, p);
      }
    }
  }

  @override
  bool shouldRepaint(DotPatternPainter old) =>
      old.dot != dot || old.radius != radius || old.spacing != spacing || old.offset != offset;
}

class _LinesPainter extends CustomPainter {
  final Color color;
  final double spacing;
  final double thickness;
  final bool vertical;
  final bool horizontal;

  const _LinesPainter({required this.color, required this.spacing, this.thickness = 1, this.vertical = false, this.horizontal = false});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    if (vertical) {
      for (var x = 0.0; x < size.width; x += spacing) {
        canvas.drawRect(Rect.fromLTWH(x, 0, thickness, size.height), p);
      }
    }
    if (horizontal) {
      for (var y = 0.0; y < size.height; y += spacing) {
        canvas.drawRect(Rect.fromLTWH(0, y, size.width, thickness), p);
      }
    }
  }

  @override
  bool shouldRepaint(_LinesPainter old) => false;
}

/// Hoạ tiết caro đen trắng (frame-checker)
class CheckerPainter extends CustomPainter {
  final double tile;
  final Color dark;
  final Color light;
  const CheckerPainter({this.tile = 8, this.dark = const Color(0xFF18181B), this.light = Colors.white});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = light);
    final p = Paint()..color = dark;
    var row = 0;
    for (var y = 0.0; y < size.height; y += tile, row++) {
      var col = 0;
      for (var x = 0.0; x < size.width; x += tile, col++) {
        if ((row + col) % 2 == 0) canvas.drawRect(Rect.fromLTWH(x, y, tile, tile), p);
      }
    }
  }

  @override
  bool shouldRepaint(CheckerPainter old) => false;
}

/// Bề mặt tường theo theme (plaster / grid / midnight / cork / locker / wood)
class WallSurface extends StatelessWidget {
  final WallThemeId theme;
  final Widget child;

  const WallSurface({super.key, required this.theme, required this.child});

  @override
  Widget build(BuildContext context) {
    late final Color bg;
    Gradient? gradient;
    final painters = <CustomPainter>[];

    switch (theme) {
      case WallThemeId.plaster:
        bg = const Color(0xFFFAF3EB);
        painters.add(const DotPatternPainter(dot: Color(0x1C1A1A1A), radius: 1, spacing: 18));
      case WallThemeId.grid:
        bg = const Color(0xFFF4F4F5);
        painters.add(const _LinesPainter(color: Color(0x0F18181B), spacing: 24, vertical: true, horizontal: true));
      case WallThemeId.midnight:
        bg = const Color(0xFF141417);
        painters.add(const DotPatternPainter(dot: Color(0x12FFFFFF), radius: 1, spacing: 20));
      case WallThemeId.vipCork:
        bg = const Color(0xFFD7B38A);
        painters.add(const DotPatternPainter(dot: Color(0x38744923), radius: 1.2, spacing: 14));
        painters.add(const DotPatternPainter(dot: Color(0x40FFF4E0), radius: 1, spacing: 21, offset: Offset(7, 7)));
      case WallThemeId.vipLocker:
        bg = const Color(0xFFCAD4E0);
        gradient = const LinearGradient(
          begin: Alignment(-0.34, -1),
          end: Alignment(0.34, 1),
          colors: [Color(0xFFCAD4E0), Color(0xFFDCE4EE), Color(0xFFBCC8D8)],
          stops: [0, 0.48, 1],
        );
        painters.add(const _LinesPainter(color: Color(0x0DFFFFFF), spacing: 48, vertical: true));
      case WallThemeId.vipWood:
        bg = const Color(0xFFE9DFD1);
        painters.add(const _LinesPainter(color: Color(0x0D785838), spacing: 34, thickness: 2, horizontal: true));
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(color: bg, gradient: gradient),
      child: Stack(
        children: [
          for (final p in painters) Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: p))),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}
