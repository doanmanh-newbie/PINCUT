import {
  AppRetroThemeId,
  FilterPresetId,
  FrameStyleId,
  PinHardwareId,
  StripLayoutId,
  StripOrientation,
  WallThemeId,
} from '@/types/booth';

export interface AppRetroThemePreset {
  id: AppRetroThemeId;
  label: string;
  subtitle: string;
  backdrop: string;
  accent: string;
  accent2: string;
  tag: string;
}

export const APP_RETRO_THEMES: AppRetroThemePreset[] = [
  {
    id: 'yellow',
    label: 'Vàng Retro',
    subtitle: 'Nắng Pop · Cyan',
    backdrop: '#FFD12E',
    accent: '#FFE135',
    accent2: '#7DD3E8',
    tag: '#D9F259',
  },
  {
    id: 'red',
    label: 'Đỏ Retro',
    subtitle: 'Cherry Diner · Vàng',
    backdrop: '#FF5447',
    accent: '#FF6B5B',
    accent2: '#FFE156',
    tag: '#FFE566',
  },
  {
    id: 'green',
    label: 'Xanh Lá Retro',
    subtitle: 'Arcade Matcha · Chanh',
    backdrop: '#3FD174',
    accent: '#6CE892',
    accent2: '#FFE135',
    tag: '#D9F259',
  },
  {
    id: 'blue',
    label: 'Xanh Dương Retro',
    subtitle: 'Cobalt Sky · Mint',
    backdrop: '#4BA0FF',
    accent: '#6EB8FF',
    accent2: '#FFE135',
    tag: '#9AF4E0',
  },
];

export function getAppRetroTheme(id: AppRetroThemeId): AppRetroThemePreset {
  return APP_RETRO_THEMES.find((t) => t.id === id) ?? APP_RETRO_THEMES[0];
}

export interface LayoutPreset {
  id: StripLayoutId;
  label: string;
  shortLabel: string;
  shotCount: number;
  cols: number;
  rows: number;
  isVip: boolean;
  aspectClass: string;
}

export interface FramePreset {
  id: FrameStyleId;
  label: string;
  isVip: boolean;
  bgClass: string;
  textClass: string;
  subTextClass: string;
  borderClass: string;
  previewSwatch: string;
  canvasBg: string;
  canvasText: string;
  hasSprockets?: boolean;
}

export interface FilterPreset {
  id: FilterPresetId;
  label: string;
  isVip: boolean;
  cssFilter: string;
  swatchColor: string;
}

export interface PinPreset {
  id: PinHardwareId;
  label: string;
  isVip: boolean;
}

export interface WallThemePreset {
  id: WallThemeId;
  label: string;
  isVip: boolean;
  wallClass: string;
  isDark: boolean;
  swatch: string;
}

export const LAYOUT_PRESETS: LayoutPreset[] = [
  {
    id: '1x4',
    label: 'Dải 4-Cut',
    shortLabel: '1×4',
    shotCount: 4,
    cols: 1,
    rows: 4,
    isVip: false,
    aspectClass: 'aspect-[3/4]',
  },
  {
    id: '2x2',
    label: 'Lưới 2×2',
    shortLabel: '2×2',
    shotCount: 4,
    cols: 2,
    rows: 2,
    isVip: false,
    aspectClass: 'aspect-[3/4]',
  },
  {
    id: '1x2',
    label: 'Dải Đôi',
    shortLabel: '1×2',
    shotCount: 2,
    cols: 1,
    rows: 2,
    isVip: false,
    aspectClass: 'aspect-[3/4]',
  },
  {
    id: '2x3',
    label: '6-Cut Studio',
    shortLabel: '2×3',
    shotCount: 6,
    cols: 2,
    rows: 3,
    isVip: true,
    aspectClass: 'aspect-[3/4]',
  },
  {
    id: 'polaroid-duo',
    label: 'Polaroid Đôi',
    shortLabel: 'INSTANT',
    shotCount: 2,
    cols: 1,
    rows: 2,
    isVip: true,
    aspectClass: 'aspect-[3/4]',
  },
];

export const FRAME_PRESETS: FramePreset[] = [
  {
    id: 'matte-white',
    label: 'Giấy Trắng',
    isVip: false,
    bgClass: 'bg-[#FCFBF9]',
    textClass: 'text-zinc-900',
    subTextClass: 'text-zinc-400',
    borderClass: 'border border-zinc-200/80',
    previewSwatch: '#FCFBF9',
    canvasBg: '#FCFBF9',
    canvasText: '#18181B',
  },
  {
    id: 'gloss-black',
    label: 'Đen Studio',
    isVip: false,
    bgClass: 'bg-[#141417]',
    textClass: 'text-zinc-50',
    subTextClass: 'text-zinc-400',
    borderClass: 'border border-zinc-800',
    previewSwatch: '#141417',
    canvasBg: '#141417',
    canvasText: '#FAFAFA',
  },
  {
    id: 'cream-paper',
    label: 'Kem Retro',
    isVip: false,
    bgClass: 'bg-[#F5E9D3]',
    textClass: 'text-[#3D2E1E]',
    subTextClass: 'text-[#8C755A]',
    borderClass: 'border border-[#E5D3B3]',
    previewSwatch: '#F5E9D3',
    canvasBg: '#F5E9D3',
    canvasText: '#3D2E1E',
  },
  {
    id: 'sakura-blush',
    label: 'Hồng Phấn',
    isVip: false,
    bgClass: 'bg-[#FBDCE6]',
    textClass: 'text-[#6A2640]',
    subTextClass: 'text-[#A65F7A]',
    borderClass: 'border border-[#F3BFD0]',
    previewSwatch: '#FBDCE6',
    canvasBg: '#FBDCE6',
    canvasText: '#6A2640',
  },
  {
    id: 'y2k-denim',
    label: 'Xanh Y2K',
    isVip: false,
    bgClass: 'bg-[#2C4770]',
    textClass: 'text-[#F0F6FF]',
    subTextClass: 'text-[#9CB7E0]',
    borderClass: 'border border-[#3E5E8E]',
    previewSwatch: '#2C4770',
    canvasBg: '#2C4770',
    canvasText: '#F0F6FF',
  },
  {
    id: 'diner-checker',
    label: 'Caro Diner',
    isVip: false,
    bgClass: 'frame-checker',
    textClass: 'text-zinc-950',
    subTextClass: 'text-zinc-700',
    borderClass: 'border border-zinc-900',
    previewSwatch: 'repeating-conic-gradient(#18181b 0% 25%, #fff 0% 50%) 50% / 10px 10px',
    canvasBg: '#FFFFFF',
    canvasText: '#18181B',
  },
  {
    id: 'vip-holo',
    label: 'Hologram',
    isVip: true,
    bgClass: 'frame-holo',
    textClass: 'text-zinc-900',
    subTextClass: 'text-zinc-600',
    borderClass: 'border border-white/80',
    previewSwatch: 'linear-gradient(135deg, #c7e8ff, #f9c8f0, #fff0b8)',
    canvasBg: '#E9E4FA',
    canvasText: '#18181B',
  },
  {
    id: 'vip-film35',
    label: 'Film 35mm',
    isVip: true,
    bgClass: 'bg-[#171513]',
    textClass: 'text-[#F3B65B]',
    subTextClass: 'text-[#B88743]',
    borderClass: 'border border-[#2F2A24]',
    previewSwatch: '#171513',
    canvasBg: '#171513',
    canvasText: '#F3B65B',
    hasSprockets: true,
  },
  {
    id: 'vip-acrylic',
    label: 'Kính Acrylic',
    isVip: true,
    bgClass: 'bg-white/75 backdrop-blur-md',
    textClass: 'text-zinc-900',
    subTextClass: 'text-zinc-500',
    borderClass: 'border-2 border-white/90',
    previewSwatch: 'linear-gradient(135deg, rgba(255,255,255,0.95), rgba(212,226,245,0.75))',
    canvasBg: '#F4F7FB',
    canvasText: '#18181B',
  },
];

export const FILTER_PRESETS: FilterPreset[] = [
  {
    id: 'studio',
    label: 'Studio Gốc',
    isVip: false,
    cssFilter: 'contrast(1.03) saturate(1.04)',
    swatchColor: '#E5E7EB',
  },
  {
    id: 'vintage90s',
    label: 'Film 90s',
    isVip: false,
    cssFilter: 'sepia(0.18) contrast(1.08) saturate(0.92) brightness(1.02)',
    swatchColor: '#DFC7A7',
  },
  {
    id: 'y2k-cool',
    label: 'Y2K Cool',
    isVip: false,
    cssFilter: 'contrast(1.12) saturate(1.15) hue-rotate(-8deg) brightness(1.04)',
    swatchColor: '#B8D4F5',
  },
  {
    id: 'warm-peach',
    label: 'Đào Ấm',
    isVip: false,
    cssFilter: 'sepia(0.12) saturate(1.2) brightness(1.05) hue-rotate(-5deg)',
    swatchColor: '#F8C6B3',
  },
  {
    id: 'mono',
    label: 'Trắng Đen',
    isVip: false,
    cssFilter: 'grayscale(1) contrast(1.18) brightness(1.03)',
    swatchColor: '#52525B',
  },
  {
    id: 'vip-fuji',
    label: 'Fuji Pro',
    isVip: true,
    cssFilter: 'contrast(1.08) saturate(1.24) sepia(0.06) brightness(1.04)',
    swatchColor: '#9ED6B8',
  },
  {
    id: 'vip-chrome',
    label: 'Chrome Flash',
    isVip: true,
    cssFilter: 'contrast(1.22) saturate(0.86) brightness(1.07)',
    swatchColor: '#CBD5E1',
  },
];

export const PIN_PRESETS: PinPreset[] = [
  { id: 'washi-cream', label: 'Băng dính kem', isVip: false },
  { id: 'washi-coral', label: 'Băng dính cam', isVip: false },
  { id: 'binder-clip', label: 'Kẹp sắt', isVip: false },
  { id: 'push-pin', label: 'Đinh ghim đỏ', isVip: false },
  { id: 'vip-pearl', label: 'Ghim ngọc trai', isVip: true },
  { id: 'vip-film-tape', label: 'Băng film 35mm', isVip: true },
];

export const WALL_THEMES: WallThemePreset[] = [
  {
    id: 'plaster',
    label: 'Tường Kem',
    isVip: false,
    wallClass: 'wall-plaster',
    isDark: false,
    swatch: '#F6F3EE',
  },
  {
    id: 'grid',
    label: 'Bảng Lưới',
    isVip: false,
    wallClass: 'wall-grid',
    isDark: false,
    swatch: '#EAECEF',
  },
  {
    id: 'midnight',
    label: 'Phòng Tối',
    isVip: false,
    wallClass: 'wall-midnight',
    isDark: true,
    swatch: '#141417',
  },
  {
    id: 'vip-cork',
    label: 'Bảng Gỗ Ghim',
    isVip: true,
    wallClass: 'wall-cork',
    isDark: false,
    swatch: '#D7B38A',
  },
  {
    id: 'vip-locker',
    label: 'Tủ Locker Y2K',
    isVip: true,
    wallClass: 'wall-locker',
    isDark: false,
    swatch: '#CAD4E0',
  },
  {
    id: 'vip-wood',
    label: 'Gỗ Cafe Nhật',
    isVip: true,
    wallClass: 'wall-wood',
    isDark: false,
    swatch: '#E9DFD1',
  },
];

export const DAILY_PROMPTS: string[] = [
  '4 kiểu mặt: Ngầu · Cười · Bất ngờ · Nửa trái tim',
  'Chụp cùng ly nước hoặc món đồ ngay trước mặt',
  'Tạo dáng 2 người ghép thành chữ V cực dính',
  'Phồng má giận dỗi rồi bật cười ở khung cuối',
  'Đeo kính râm hoặc che nửa mặt cực bí ẩn',
];

export const VIRTUAL_STUDIO_BACKDROPS = [
  { id: 'sky', label: 'Xanh Haru', photo: '/images/booth-blue-duo.png', color: '#8CC4EB' },
  { id: 'cream', label: 'Kem Sữa', photo: '/images/booth-cream-solo.png', color: '#E8DEC8' },
  { id: 'pink', label: 'Hồng Y2K', photo: '/images/booth-pink-glasses.png', color: '#F7BFD6' },
  { id: 'mint', label: 'Bạc Hà', photo: '/images/booth-mint-heart.png', color: '#BBE4DE' },
  { id: 'yellow', label: 'Vàng Bơ', photo: '/images/booth-yellow-silly.png', color: '#EFE09E' },
  { id: 'lavender', label: 'Tím Khói', photo: '/images/booth-lavender-trio.png', color: '#C8C2DE' },
  { id: 'sage', label: 'Xanh Rêu', photo: '/images/booth-sage-couple.png', color: '#9BA892' },
  { id: 'peach', label: 'Cam Đào', photo: '/images/booth-peach-guy.png', color: '#E8B692' },
];

export function getFramePreset(id: FrameStyleId): FramePreset {
  return FRAME_PRESETS.find((f) => f.id === id) ?? FRAME_PRESETS[0];
}

export function getLayoutPreset(id: StripLayoutId): LayoutPreset {
  return LAYOUT_PRESETS.find((l) => l.id === id) ?? LAYOUT_PRESETS[0];
}

export function getEffectiveLayout(
  id: StripLayoutId,
  orientation: StripOrientation = 'portrait'
): LayoutPreset {
  const base = getLayoutPreset(id);
  if (orientation !== 'landscape') return base;

  switch (id) {
    case '1x4':
      return {
        ...base,
        label: 'Dải Ngang 4-Cut',
        shortLabel: '4×1',
        cols: 4,
        rows: 1,
        aspectClass: 'aspect-[4/5]',
      };
    case '1x2':
      return {
        ...base,
        label: 'Đôi Ngang',
        shortLabel: '2×1',
        cols: 2,
        rows: 1,
        aspectClass: 'aspect-[4/3]',
      };
    case '2x2':
      return {
        ...base,
        label: 'Lưới Ngang 2×2',
        shortLabel: '2×2',
        cols: 2,
        rows: 2,
        aspectClass: 'aspect-[4/3]',
      };
    case '2x3':
      return {
        ...base,
        label: '6-Cut Ngang',
        shortLabel: '3×2',
        cols: 3,
        rows: 2,
        aspectClass: 'aspect-[4/3]',
      };
    case 'polaroid-duo':
      return {
        ...base,
        label: 'Polaroid Ngang',
        shortLabel: 'INSTANT',
        cols: 2,
        rows: 1,
        aspectClass: 'aspect-[4/3]',
      };
    default:
      return base;
  }
}

export function getFilterPreset(id: FilterPresetId): FilterPreset {
  return FILTER_PRESETS.find((f) => f.id === id) ?? FILTER_PRESETS[0];
}

export function getWallTheme(id: WallThemeId): WallThemePreset {
  return WALL_THEMES.find((w) => w.id === id) ?? WALL_THEMES[0];
}

/**
 * Outer frame width (px) per strip layout & view context.
 * Resizes the OUTER strip card so photos always remain 100% flush edge-to-edge without cropping.
 */
export function getStripOuterWidth(
  layoutId: StripLayoutId,
  orientation: StripOrientation = 'portrait',
  isVideoClip = false,
  context: 'ribbon' | 'wall' | 'preview' | 'inspect' = 'wall'
): number {
  const isLandscape = orientation === 'landscape';

  if (context === 'ribbon') {
    if (isVideoClip) return isLandscape ? 98 : 70;
    if (isLandscape) {
      if (layoutId === '1x4') return 134;
      if (layoutId === '2x3') return 120;
      return 104;
    }
    if (layoutId === '1x4') return 42;
    if (layoutId === '1x2' || layoutId === 'polaroid-duo') return 60;
    if (layoutId === '2x3') return 76;
    return 84; // 2x2
  }

  if (context === 'wall') {
    if (isVideoClip) return isLandscape ? 204 : 144;
    if (isLandscape) {
      if (layoutId === '1x4') return 234;
      if (layoutId === '2x3') return 216;
      return 204;
    }
    if (layoutId === '1x4') return 102;
    if (layoutId === '1x2' || layoutId === 'polaroid-duo') return 126;
    if (layoutId === '2x3') return 154;
    return 162; // 2x2
  }

  if (context === 'preview') {
    if (isVideoClip) return isLandscape ? 316 : 224;
    if (isLandscape) return 326;
    if (layoutId === '1x4') return 138;
    if (layoutId === '1x2' || layoutId === 'polaroid-duo') return 176;
    if (layoutId === '2x3') return 216;
    return 234; // 2x2
  }

  // inspect
  if (isVideoClip) return isLandscape ? 336 : 264;
  if (isLandscape) return 344;
  if (layoutId === '1x4') return 164;
  if (layoutId === '1x2' || layoutId === 'polaroid-duo') return 214;
  if (layoutId === '2x3') return 248;
  return 270; // 2x2
}
