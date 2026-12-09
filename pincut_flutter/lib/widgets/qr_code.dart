import 'package:flutter/material.dart';

/// Mã QR trang trí sinh từ seed (chuyển từ QrCodeSvg.tsx)
class QrCodeView extends StatelessWidget {
  final String seed;
  final double size;
  final Color fg;
  final Color bg;

  const QrCodeView({
    super.key,
    required this.seed,
    this.size = 164,
    this.fg = const Color(0xFF18181B),
    this.bg = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'QR Code $seed',
      child: CustomPaint(size: Size.square(size), painter: _QrPainter(_buildMatrix(seed), fg, bg)),
    );
  }
}

int _imul(int a, int b) => (a * b) & 0xFFFFFFFF;

int _hashString(String str) {
  var hash = 2166136261;
  for (final unit in str.codeUnits) {
    hash ^= unit;
    hash = _imul(hash, 16777619);
  }
  return hash & 0xFFFFFFFF;
}

List<List<bool>> _buildMatrix(String seed) {
  const grid = 21;
  final m = List.generate(grid, (_) => List.filled(grid, false));

  void finder(int r0, int c0) {
    for (var r = 0; r < 7; r++) {
      for (var c = 0; c < 7; c++) {
        final outer = r == 0 || r == 6 || c == 0 || c == 6;
        final inner = r >= 2 && r <= 4 && c >= 2 && c <= 4;
        m[r0 + r][c0 + c] = outer || inner;
      }
    }
  }

  finder(0, 0);
  finder(0, grid - 7);
  finder(grid - 7, 0);

  var state = _hashString(seed);
  for (var r = 0; r < grid; r++) {
    for (var c = 0; c < grid; c++) {
      final tl = r < 8 && c < 8;
      final tr = r < 8 && c >= grid - 8;
      final bl = r >= grid - 8 && c < 8;
      final center = r >= 8 && r <= 12 && c >= 8 && c <= 12;
      if (tl || tr || bl || center) continue;
      state = (_imul(state, 1664525) + 1013904223) & 0xFFFFFFFF;
      m[r][c] = (state & 3) == 0 || (state & 7) == 1;
    }
  }
  return m;
}

class _QrPainter extends CustomPainter {
  final List<List<bool>> cells;
  final Color fg;
  final Color bg;
  _QrPainter(this.cells, this.fg, this.bg);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.scale(s);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 100, 100), const Radius.circular(8)), Paint()..color = bg);
    const grid = 21;
    const cell = 100 / (grid + 2);
    final p = Paint()..color = fg;
    for (var r = 0; r < grid; r++) {
      for (var c = 0; c < grid; c++) {
        if (!cells[r][c]) continue;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH((c + 1) * cell, (r + 1) * cell, cell * 0.92, cell * 0.92),
            const Radius.circular(cell * 0.24),
          ),
          p,
        );
      }
    }
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(40.5, 40.5, 19, 19), const Radius.circular(4.5)), Paint()..color = bg);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(42.5, 42.5, 15, 15), const Radius.circular(3.5)),
        Paint()..color = const Color(0xFFFF4D3D));
    canvas.drawCircle(const Offset(50, 50), 3.4, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.cells != cells;
}
