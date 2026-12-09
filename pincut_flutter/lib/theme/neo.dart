import 'package:flutter/material.dart';

import '../data/booth_presets.dart';

/// Hệ màu "Soft Neo-Brutalism" (chuyển từ src/index.css)
class Neo {
  static const ink = Color(0xFF1A1A1A);
  static const surface = Color(0xFFFAF3EB);
  static const card = Color(0xFFFCF6EE);
  static const white = Colors.white;
  static const coral = Color(0xFFFF6B5B);
  static const red = Color(0xFFFF4D3D);
  static const noteYellow = Color(0xFFFFF8D6);

  static const zinc300 = Color(0xFFD4D4D8);
  static const zinc400 = Color(0xFFA1A1AA);
  static const zinc500 = Color(0xFF71717A);
  static const zinc600 = Color(0xFF52525B);
  static const zinc700 = Color(0xFF3F3F46);
  static const zinc800 = Color(0xFF27272A);
  static const zinc900 = Color(0xFF18181B);

  static List<BoxShadow> shadow(double d, [Color color = ink]) =>
      [BoxShadow(color: color, offset: Offset(d, d), blurRadius: 0)];

  // Kiểu chữ (font đóng gói trong assets/fonts, chạy được khi mất mạng)
  static TextStyle sans({double size = 12, FontWeight weight = FontWeight.w400, Color color = ink, double? height, double? letterSpacing}) =>
      TextStyle(fontFamily: 'BeVietnamPro', fontSize: size, fontWeight: weight, color: color, height: height, letterSpacing: letterSpacing);

  /// Bricolage Grotesque là font biến thiên: đặt trục 'wght' để độ đậm hiển thị đúng.
  static TextStyle display({double size = 14, FontWeight weight = FontWeight.w800, Color color = ink, double? height, double? letterSpacing}) =>
      TextStyle(
        fontFamily: 'BricolageGrotesque',
        fontSize: size,
        fontWeight: weight,
        fontVariations: [FontVariation.weight(weight.value.toDouble())],
        color: color,
        height: height,
        letterSpacing: letterSpacing,
      );

  static TextStyle mono({double size = 10, FontWeight weight = FontWeight.w700, Color color = ink, double? letterSpacing, double? height}) =>
      TextStyle(fontFamily: 'SpaceMono', fontSize: size, fontWeight: weight, color: color, letterSpacing: letterSpacing, height: height);

  static TextStyle hand({double size = 14, Color color = ink, double? height}) =>
      TextStyle(fontFamily: 'PatrickHand', fontSize: size, color: color, height: height);
}

/// Cung cấp bảng màu Retro (accent, accent2, tag...) cho cây widget.
class RetroTheme extends InheritedWidget {
  final AppRetroThemePreset preset;

  const RetroTheme({super.key, required this.preset, required super.child});

  static AppRetroThemePreset of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RetroTheme>()?.preset ?? appRetroThemes.first;

  @override
  bool updateShouldNotify(RetroTheme oldWidget) => oldWidget.preset.id != preset.id;
}

extension RetroContext on BuildContext {
  AppRetroThemePreset get retro => RetroTheme.of(this);
}
