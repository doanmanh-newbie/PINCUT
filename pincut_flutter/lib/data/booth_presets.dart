import 'package:flutter/material.dart';

import '../models/booth.dart';
import '../utils/css_filter.dart';

// Chuyển từ src/data/boothPresets.ts

class AppRetroThemePreset {
  final AppRetroThemeId id;
  final String label;
  final String subtitle;
  final Color backdrop;
  final Color accent;
  final Color accent2;
  final Color tag;
  final Color highlight;
  final Color highlightSoft;

  const AppRetroThemePreset({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.backdrop,
    required this.accent,
    required this.accent2,
    required this.tag,
    required this.highlight,
    required this.highlightSoft,
  });
}

const List<AppRetroThemePreset> appRetroThemes = [
  AppRetroThemePreset(
    id: AppRetroThemeId.yellow,
    label: 'Vàng Retro',
    subtitle: 'Nắng Pop · Cyan',
    backdrop: Color(0xFFFFD12E),
    accent: Color(0xFFFFE135),
    accent2: Color(0xFF7DD3E8),
    tag: Color(0xFFD9F259),
    highlight: Color(0xFFFFE135),
    highlightSoft: Color(0x59FFE135),
  ),
  AppRetroThemePreset(
    id: AppRetroThemeId.red,
    label: 'Đỏ Retro',
    subtitle: 'Cherry Diner · Vàng',
    backdrop: Color(0xFFFF5447),
    accent: Color(0xFFFF6B5B),
    accent2: Color(0xFFFFE156),
    tag: Color(0xFFFFE566),
    highlight: Color(0xFFFF7A6B),
    highlightSoft: Color(0x59FF6B5B),
  ),
  AppRetroThemePreset(
    id: AppRetroThemeId.green,
    label: 'Xanh Lá Retro',
    subtitle: 'Arcade Matcha · Chanh',
    backdrop: Color(0xFF3FD174),
    accent: Color(0xFF6CE892),
    accent2: Color(0xFFFFE135),
    tag: Color(0xFFD9F259),
    highlight: Color(0xFF6CE892),
    highlightSoft: Color(0x596CE892),
  ),
  AppRetroThemePreset(
    id: AppRetroThemeId.blue,
    label: 'Xanh Dương Retro',
    subtitle: 'Cobalt Sky · Mint',
    backdrop: Color(0xFF4BA0FF),
    accent: Color(0xFF6EB8FF),
    accent2: Color(0xFFFFE135),
    tag: Color(0xFF9AF4E0),
    highlight: Color(0xFF6EB8FF),
    highlightSoft: Color(0x596EB8FF),
  ),
];

AppRetroThemePreset getAppRetroTheme(AppRetroThemeId id) =>
    appRetroThemes.firstWhere((t) => t.id == id, orElse: () => appRetroThemes.first);

class LayoutPreset {
  final StripLayoutId id;
  final String label;
  final String shortLabel;
  final int shotCount;
  final int cols;
  final int rows;
  final bool isVip;

  const LayoutPreset({
    required this.id,
    required this.label,
    required this.shortLabel,
    required this.shotCount,
    required this.cols,
    required this.rows,
    required this.isVip,
  });

  LayoutPreset copyWith({String? label, String? shortLabel, int? cols, int? rows}) => LayoutPreset(
        id: id,
        label: label ?? this.label,
        shortLabel: shortLabel ?? this.shortLabel,
        shotCount: shotCount,
        cols: cols ?? this.cols,
        rows: rows ?? this.rows,
        isVip: isVip,
      );
}

class FramePreset {
  final FrameStyleId id;
  final String label;
  final bool isVip;

  /// Màu nền khung (với khung đặc biệt như caro/holo sẽ vẽ riêng)
  final Color bg;
  final Gradient? bgGradient;
  final Color text;
  final Color subText;
  final Color canvasBg;
  final Color canvasText;
  final Color? swatchColor;
  final Gradient? swatchGradient;
  final bool hasSprockets;

  const FramePreset({
    required this.id,
    required this.label,
    required this.isVip,
    required this.bg,
    this.bgGradient,
    required this.text,
    required this.subText,
    required this.canvasBg,
    required this.canvasText,
    this.swatchColor,
    this.swatchGradient,
    this.hasSprockets = false,
  });
}

class FilterPreset {
  final FilterPresetId id;
  final String label;
  final bool isVip;
  final List<CssOp> ops;
  final Color swatchColor;

  const FilterPreset({
    required this.id,
    required this.label,
    required this.isVip,
    required this.ops,
    required this.swatchColor,
  });

  ColorFilter get colorFilter => cssFilter(ops);
}

class PinPreset {
  final PinHardwareId id;
  final String label;
  final bool isVip;
  const PinPreset({required this.id, required this.label, required this.isVip});
}

class WallThemePreset {
  final WallThemeId id;
  final String label;
  final bool isVip;
  final bool isDark;
  final Color swatch;
  const WallThemePreset({
    required this.id,
    required this.label,
    required this.isVip,
    required this.isDark,
    required this.swatch,
  });
}

const List<LayoutPreset> layoutPresets = [
  LayoutPreset(id: StripLayoutId.l1x4, label: 'Dải 4-Cut', shortLabel: '1×4', shotCount: 4, cols: 1, rows: 4, isVip: false),
  LayoutPreset(id: StripLayoutId.l2x2, label: 'Lưới 2×2', shortLabel: '2×2', shotCount: 4, cols: 2, rows: 2, isVip: false),
  LayoutPreset(id: StripLayoutId.l1x2, label: 'Dải Đôi', shortLabel: '1×2', shotCount: 2, cols: 1, rows: 2, isVip: false),
  LayoutPreset(id: StripLayoutId.l2x3, label: '6-Cut Studio', shortLabel: '2×3', shotCount: 6, cols: 2, rows: 3, isVip: true),
  LayoutPreset(id: StripLayoutId.polaroidDuo, label: 'Polaroid Đôi', shortLabel: 'INSTANT', shotCount: 2, cols: 1, rows: 2, isVip: true),
];

const _zinc900 = Color(0xFF18181B);

const List<FramePreset> framePresets = [
  FramePreset(
    id: FrameStyleId.matteWhite,
    label: 'Giấy Trắng',
    isVip: false,
    bg: Color(0xFFFCFBF9),
    text: _zinc900,
    subText: Color(0xFFA1A1AA),
    swatchColor: Color(0xFFFCFBF9),
    canvasBg: Color(0xFFFCFBF9),
    canvasText: Color(0xFF18181B),
  ),
  FramePreset(
    id: FrameStyleId.glossBlack,
    label: 'Đen Studio',
    isVip: false,
    bg: Color(0xFF141417),
    text: Color(0xFFFAFAFA),
    subText: Color(0xFFA1A1AA),
    swatchColor: Color(0xFF141417),
    canvasBg: Color(0xFF141417),
    canvasText: Color(0xFFFAFAFA),
  ),
  FramePreset(
    id: FrameStyleId.creamPaper,
    label: 'Kem Retro',
    isVip: false,
    bg: Color(0xFFF5E9D3),
    text: Color(0xFF3D2E1E),
    subText: Color(0xFF8C755A),
    swatchColor: Color(0xFFF5E9D3),
    canvasBg: Color(0xFFF5E9D3),
    canvasText: Color(0xFF3D2E1E),
  ),
  FramePreset(
    id: FrameStyleId.sakuraBlush,
    label: 'Hồng Phấn',
    isVip: false,
    bg: Color(0xFFFBDCE6),
    text: Color(0xFF6A2640),
    subText: Color(0xFFA65F7A),
    swatchColor: Color(0xFFFBDCE6),
    canvasBg: Color(0xFFFBDCE6),
    canvasText: Color(0xFF6A2640),
  ),
  FramePreset(
    id: FrameStyleId.y2kDenim,
    label: 'Xanh Y2K',
    isVip: false,
    bg: Color(0xFF2C4770),
    text: Color(0xFFF0F6FF),
    subText: Color(0xFF9CB7E0),
    swatchColor: Color(0xFF2C4770),
    canvasBg: Color(0xFF2C4770),
    canvasText: Color(0xFFF0F6FF),
  ),
  FramePreset(
    id: FrameStyleId.dinerChecker,
    label: 'Caro Diner',
    isVip: false,
    bg: Color(0xFFFFFFFF),
    text: Color(0xFF09090B),
    subText: Color(0xFF3F3F46),
    canvasBg: Color(0xFFFFFFFF),
    canvasText: Color(0xFF18181B),
  ),
  FramePreset(
    id: FrameStyleId.vipHolo,
    label: 'Hologram',
    isVip: true,
    bg: Color(0xFFE9E4FA),
    bgGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFE8F4FF), Color(0xFFF9D8F2), Color(0xFFDFF8E7), Color(0xFFFFF2C6), Color(0xFFD7E5FF), Color(0xFFF6DAF4)],
      stops: [0, 0.22, 0.46, 0.68, 0.86, 1],
    ),
    text: _zinc900,
    subText: Color(0xFF52525B),
    swatchGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFC7E8FF), Color(0xFFF9C8F0), Color(0xFFFFF0B8)],
    ),
    canvasBg: Color(0xFFE9E4FA),
    canvasText: Color(0xFF18181B),
  ),
  FramePreset(
    id: FrameStyleId.vipFilm35,
    label: 'Film 35mm',
    isVip: true,
    bg: Color(0xFF171513),
    text: Color(0xFFF3B65B),
    subText: Color(0xFFB88743),
    swatchColor: Color(0xFF171513),
    canvasBg: Color(0xFF171513),
    canvasText: Color(0xFFF3B65B),
    hasSprockets: true,
  ),
  FramePreset(
    id: FrameStyleId.vipAcrylic,
    label: 'Kính Acrylic',
    isVip: true,
    bg: Color(0xBFFFFFFF),
    text: _zinc900,
    subText: Color(0xFF71717A),
    swatchGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xF2FFFFFF), Color(0xBFD4E2F5)],
    ),
    canvasBg: Color(0xFFF4F7FB),
    canvasText: Color(0xFF18181B),
  ),
];

const List<FilterPreset> filterPresets = [
  FilterPreset(
    id: FilterPresetId.studio,
    label: 'Studio Gốc',
    isVip: false,
    ops: [Contrast(1.03), Saturate(1.04)],
    swatchColor: Color(0xFFE5E7EB),
  ),
  FilterPreset(
    id: FilterPresetId.vintage90s,
    label: 'Film 90s',
    isVip: false,
    ops: [Sepia(0.18), Contrast(1.08), Saturate(0.92), Brightness(1.02)],
    swatchColor: Color(0xFFDFC7A7),
  ),
  FilterPreset(
    id: FilterPresetId.y2kCool,
    label: 'Y2K Cool',
    isVip: false,
    ops: [Contrast(1.12), Saturate(1.15), HueRotate(-8), Brightness(1.04)],
    swatchColor: Color(0xFFB8D4F5),
  ),
  FilterPreset(
    id: FilterPresetId.warmPeach,
    label: 'Đào Ấm',
    isVip: false,
    ops: [Sepia(0.12), Saturate(1.2), Brightness(1.05), HueRotate(-5)],
    swatchColor: Color(0xFFF8C6B3),
  ),
  FilterPreset(
    id: FilterPresetId.mono,
    label: 'Trắng Đen',
    isVip: false,
    ops: [Grayscale(1), Contrast(1.18), Brightness(1.03)],
    swatchColor: Color(0xFF52525B),
  ),
  FilterPreset(
    id: FilterPresetId.vipFuji,
    label: 'Fuji Pro',
    isVip: true,
    ops: [Contrast(1.08), Saturate(1.24), Sepia(0.06), Brightness(1.04)],
    swatchColor: Color(0xFF9ED6B8),
  ),
  FilterPreset(
    id: FilterPresetId.vipChrome,
    label: 'Chrome Flash',
    isVip: true,
    ops: [Contrast(1.22), Saturate(0.86), Brightness(1.07)],
    swatchColor: Color(0xFFCBD5E1),
  ),
];

const List<PinPreset> pinPresets = [
  PinPreset(id: PinHardwareId.washiCream, label: 'Băng dính kem', isVip: false),
  PinPreset(id: PinHardwareId.washiCoral, label: 'Băng dính cam', isVip: false),
  PinPreset(id: PinHardwareId.binderClip, label: 'Kẹp sắt', isVip: false),
  PinPreset(id: PinHardwareId.pushPin, label: 'Đinh ghim đỏ', isVip: false),
  PinPreset(id: PinHardwareId.vipPearl, label: 'Ghim ngọc trai', isVip: true),
  PinPreset(id: PinHardwareId.vipFilmTape, label: 'Băng film 35mm', isVip: true),
];

const List<WallThemePreset> wallThemes = [
  WallThemePreset(id: WallThemeId.plaster, label: 'Tường Kem', isVip: false, isDark: false, swatch: Color(0xFFF6F3EE)),
  WallThemePreset(id: WallThemeId.grid, label: 'Bảng Lưới', isVip: false, isDark: false, swatch: Color(0xFFEAECEF)),
  WallThemePreset(id: WallThemeId.midnight, label: 'Phòng Tối', isVip: false, isDark: true, swatch: Color(0xFF141417)),
  WallThemePreset(id: WallThemeId.vipCork, label: 'Bảng Gỗ Ghim', isVip: true, isDark: false, swatch: Color(0xFFD7B38A)),
  WallThemePreset(id: WallThemeId.vipLocker, label: 'Tủ Locker Y2K', isVip: true, isDark: false, swatch: Color(0xFFCAD4E0)),
  WallThemePreset(id: WallThemeId.vipWood, label: 'Gỗ Cafe Nhật', isVip: true, isDark: false, swatch: Color(0xFFE9DFD1)),
];

const List<String> dailyPrompts = [
  '4 kiểu mặt: Ngầu · Cười · Bất ngờ · Nửa trái tim',
  'Chụp cùng ly nước hoặc món đồ ngay trước mặt',
  'Tạo dáng 2 người ghép thành chữ V cực dính',
  'Phồng má giận dỗi rồi bật cười ở khung cuối',
  'Đeo kính râm hoặc che nửa mặt cực bí ẩn',
];

class StudioBackdrop {
  final String id;
  final String label;
  final String photo;
  final Color color;
  const StudioBackdrop(this.id, this.label, this.photo, this.color);
}

const List<StudioBackdrop> virtualStudioBackdrops = [
  StudioBackdrop('sky', 'Xanh Haru', 'assets/images/booth-blue-duo.png', Color(0xFF8CC4EB)),
  StudioBackdrop('cream', 'Kem Sữa', 'assets/images/booth-cream-solo.png', Color(0xFFE8DEC8)),
  StudioBackdrop('pink', 'Hồng Y2K', 'assets/images/booth-pink-glasses.png', Color(0xFFF7BFD6)),
  StudioBackdrop('mint', 'Bạc Hà', 'assets/images/booth-mint-heart.png', Color(0xFFBBE4DE)),
  StudioBackdrop('yellow', 'Vàng Bơ', 'assets/images/booth-yellow-silly.png', Color(0xFFEFE09E)),
  StudioBackdrop('lavender', 'Tím Khói', 'assets/images/booth-lavender-trio.png', Color(0xFFC8C2DE)),
  StudioBackdrop('sage', 'Xanh Rêu', 'assets/images/booth-sage-couple.png', Color(0xFF9BA892)),
  StudioBackdrop('peach', 'Cam Đào', 'assets/images/booth-peach-guy.png', Color(0xFFE8B692)),
];

FramePreset getFramePreset(FrameStyleId id) => framePresets.firstWhere((f) => f.id == id);

LayoutPreset getLayoutPreset(StripLayoutId id) => layoutPresets.firstWhere((l) => l.id == id);

LayoutPreset getEffectiveLayout(StripLayoutId id, [StripOrientation orientation = StripOrientation.portrait]) {
  final base = getLayoutPreset(id);
  if (orientation != StripOrientation.landscape) return base;
  switch (id) {
    case StripLayoutId.l1x4:
      return base.copyWith(label: 'Dải Ngang 4-Cut', shortLabel: '4×1', cols: 4, rows: 1);
    case StripLayoutId.l1x2:
      return base.copyWith(label: 'Đôi Ngang', shortLabel: '2×1', cols: 2, rows: 1);
    case StripLayoutId.l2x2:
      return base.copyWith(label: 'Lưới Ngang 2×2', shortLabel: '2×2', cols: 2, rows: 2);
    case StripLayoutId.l2x3:
      return base.copyWith(label: '6-Cut Ngang', shortLabel: '3×2', cols: 3, rows: 2);
    case StripLayoutId.polaroidDuo:
      return base.copyWith(label: 'Polaroid Ngang', shortLabel: 'INSTANT', cols: 2, rows: 1);
  }
}

FilterPreset getFilterPreset(FilterPresetId id) => filterPresets.firstWhere((f) => f.id == id);

WallThemePreset getWallTheme(WallThemeId id) => wallThemes.firstWhere((w) => w.id == id);

enum StripSize { ribbon, wall, preview, inspect }

/// Chiều rộng khung ngoài (px) theo layout & ngữ cảnh hiển thị.
double getStripOuterWidth(
  StripLayoutId layoutId, [
  StripOrientation orientation = StripOrientation.portrait,
  bool isVideoClip = false,
  StripSize context = StripSize.wall,
]) {
  final isLandscape = orientation == StripOrientation.landscape;
  final isDuo = layoutId == StripLayoutId.l1x2 || layoutId == StripLayoutId.polaroidDuo;

  switch (context) {
    case StripSize.ribbon:
      if (isVideoClip) return isLandscape ? 98 : 70;
      if (isLandscape) {
        if (layoutId == StripLayoutId.l1x4) return 134;
        if (layoutId == StripLayoutId.l2x3) return 120;
        return 104;
      }
      if (layoutId == StripLayoutId.l1x4) return 42;
      if (isDuo) return 60;
      if (layoutId == StripLayoutId.l2x3) return 76;
      return 84;
    case StripSize.wall:
      if (isVideoClip) return isLandscape ? 204 : 144;
      if (isLandscape) {
        if (layoutId == StripLayoutId.l1x4) return 234;
        if (layoutId == StripLayoutId.l2x3) return 216;
        return 204;
      }
      if (layoutId == StripLayoutId.l1x4) return 102;
      if (isDuo) return 126;
      if (layoutId == StripLayoutId.l2x3) return 154;
      return 162;
    case StripSize.preview:
      if (isVideoClip) return isLandscape ? 316 : 224;
      if (isLandscape) return 326;
      if (layoutId == StripLayoutId.l1x4) return 138;
      if (isDuo) return 176;
      if (layoutId == StripLayoutId.l2x3) return 216;
      return 234;
    case StripSize.inspect:
      if (isVideoClip) return isLandscape ? 336 : 264;
      if (isLandscape) return 344;
      if (layoutId == StripLayoutId.l1x4) return 164;
      if (isDuo) return 214;
      if (layoutId == StripLayoutId.l2x3) return 248;
      return 270;
  }
}
