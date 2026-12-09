import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/neo.dart';
import '../widgets/neo_widgets.dart';

const _freeFeatures = [
  'Chụp không giới hạn dải 1×4, 2×2, 1×2 & quay Video chạy trực tiếp trong khung',
  '6 khung photobooth kinh điển & 5 bộ lọc màu film',
  'Tự do di chuyển khung ảnh trên tường cá nhân & xem dây ảnh bạn bè',
  'Chọn đăng cho mọi người hoặc gửi riêng từng bạn thân',
  'Lưu ảnh HD & video hậu trường trực tiếp về máy',
];

const _vipFeatures = [
  (
    LucideIcons.tag,
    'Gắn Thẻ Bạn Bè & Đồng Bộ Tường Cá Nhân',
    'Gắn avatar nhỏ của bạn bè trực tiếp lên dải ảnh, tự do kéo thả vị trí và tự động lưu vào tường của người được thẻ.',
    Color(0xFFD9F259),
  ),
  (
    LucideIcons.frame,
    'Khung Độc Quyền Signature',
    'Hologram ánh kim chuyển sắc, Film 35mm đục lỗ & Kính Acrylic trong suốt.',
    Color(0xFF7DD3E8),
  ),
  (
    LucideIcons.layers,
    'Layout 6-Cut & Polaroid Đôi',
    'Mở khóa thêm bố cục studio cao cấp và 2 tone màu Fuji Pro, Chrome Flash.',
    Color(0xFFFFE135),
  ),
  (
    LucideIcons.palette,
    'Tường Triển Lãm, Ghim Cao Cấp & Xuất 4K',
    'Nền Bảng Gỗ Ghim, Tủ Locker Y2K, Cafe Nhật, ghim ngọc trai & lưu ảnh 4K không watermark.',
    Color(0xFFFF6B5B),
  ),
];

/// So sánh gói Thường & VIP + nút bật thử (chuyển từ VipModal.tsx)
class VipModal extends StatelessWidget {
  final bool isVip;
  final VoidCallback onToggleVip;
  final VoidCallback onClose;

  const VipModal({super.key, required this.isVip, required this.onToggleVip, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final retro = context.retro;
    return NeoSheet(
      onDismiss: onClose,
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // Banner tiêu đề
          Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            decoration: BoxDecoration(color: retro.accent, border: const Border(bottom: BorderSide(color: Neo.ink, width: 2))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                NeoBox(
                  color: retro.tag,
                  radius: 999,
                  borderWidth: 1.6,
                  shadow: 2,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: IconText(icon: LucideIcons.crown, gap: 6, text: 'PINCUT+ PASS', style: Neo.mono(size: 10, letterSpacing: 2)),
                ),
                const Spacer(),
                NeoIconButton(icon: LucideIcons.x, size: 32, iconSize: 16, tooltip: 'Đóng', onTap: onClose),
              ]),
              const SizedBox(height: 12),
              Text('Trình bày tấm ảnh photobooth đẳng cấp hơn', style: Neo.sans(size: 20, weight: FontWeight.w800, letterSpacing: -0.4)),
              const SizedBox(height: 4),
              Text(
                'Bản thường đã đủ trọn vẹn cho nhu cầu chụp mỗi ngày. Nâng cấp PINCUT+ khi bạn muốn bộ khung, nền tường và chất lượng in độc bản.',
                style: Neo.sans(size: 12, color: Neo.zinc800, height: 1.6),
              ),
            ]),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              // Đặc quyền VIP
              Text('ĐẶC QUYỀN VIP · 39.000đ / THÁNG', style: Neo.mono(size: 10, letterSpacing: 2)),
              const SizedBox(height: 10),
              for (final (icon, title, desc, color) in _vipFeatures)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: NeoBox(
                    color: Colors.white,
                    radius: 16,
                    padding: const EdgeInsets.all(12),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Neo.ink, width: 1.5),
                        ),
                        child: Icon(icon, size: 18, color: Neo.ink),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(title, style: Neo.sans(size: 12, weight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text(desc, style: Neo.sans(size: 11, color: Neo.zinc600, height: 1.4)),
                        ]),
                      ),
                    ]),
                  ),
                ),
              const SizedBox(height: 6),

              // Gói miễn phí
              NeoBox(
                color: retro.tag,
                radius: 16,
                borderWidth: 1.6,
                shadow: 2,
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('BẢN THƯỜNG (MIỄN PHÍ TRỌN ĐỜI)', style: Neo.mono(size: 10, letterSpacing: 2)),
                  const SizedBox(height: 8),
                  for (final item in _freeFeatures)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Padding(padding: EdgeInsets.only(top: 2), child: Icon(LucideIcons.check, size: 14, color: Neo.ink)),
                        const SizedBox(width: 8),
                        Expanded(child: Text(item, style: Neo.sans(size: 11, color: Neo.zinc800))),
                      ]),
                    ),
                ]),
              ),
              const SizedBox(height: 20),

              // Nút bật thử VIP
              NeoButton.big(
                onTap: onToggleVip,
                color: isVip ? Colors.white : retro.accent,
                radius: 16,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(LucideIcons.sparkles, size: 16, color: Neo.ink),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      isVip ? 'Đang bật VIP (Chạm để chuyển về bản Thường)' : 'Bật chế độ VIP dùng thử ngay (Demo)',
                      textAlign: TextAlign.center,
                      style: Neo.sans(size: 12, weight: FontWeight.w800),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 8),
              Text(
                'Nút chuyển nhanh giúp bạn test toàn bộ tính năng bản Thường & VIP trên giao diện này.',
                textAlign: TextAlign.center,
                style: Neo.sans(size: 10, color: Neo.zinc600),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
