import React from 'react';
import { Check, Crown, Frame, Layers, Palette, Sparkles, Tag, X } from 'lucide-react';

interface VipModalProps {
  isVip: boolean;
  onToggleVip: () => void;
  onClose: () => void;
}

const FREE_FEATURES = [
  'Chụp không giới hạn dải 1×4, 2×2, 1×2 & quay Video chạy trực tiếp trong khung',
  '6 khung photobooth kinh điển & 5 bộ lọc màu film',
  'Tự do di chuyển khung ảnh trên tường cá nhân & xem dây ảnh bạn bè',
  'Chọn đăng cho mọi người hoặc gửi riêng từng bạn thân',
  'Lưu ảnh HD & video hậu trường trực tiếp về máy',
];

const VIP_FEATURES = [
  {
    icon: Tag,
    title: 'Gắn Thẻ Bạn Bè & Đồng Bộ Tường Cá Nhân',
    desc: 'Gắn avatar nhỏ của bạn bè trực tiếp lên dải ảnh, tự do kéo thả vị trí và tự động lưu vào tường của người được thẻ.',
  },
  {
    icon: Frame,
    title: 'Khung Độc Quyền Signature',
    desc: 'Hologram ánh kim chuyển sắc, Film 35mm đục lỗ & Kính Acrylic trong suốt.',
  },
  {
    icon: Layers,
    title: 'Layout 6-Cut & Polaroid Đôi',
    desc: 'Mở khóa thêm bố cục studio cao cấp và 2 tone màu Fuji Pro, Chrome Flash.',
  },
  {
    icon: Palette,
    title: 'Tường Triển Lãm, Ghim Cao Cấp & Xuất 4K',
    desc: 'Nền Bảng Gỗ Ghim, Tủ Locker Y2K, Cafe Nhật, ghim ngọc trai & lưu ảnh 4K không watermark.',
  },
];

export const VipModal: React.FC<VipModalProps> = ({ isVip, onToggleVip, onClose }) => {
  return (
    <div className="absolute inset-0 z-50 flex flex-col justify-end bg-[#1A1A1A]/50 p-2">
      <div className="neo-card no-scrollbar max-h-[94%] overflow-y-auto rounded-[22px] text-[#1A1A1A]">
        {/* Header Banner */}
        <div className="neo-bg-accent border-b-2 border-[#1A1A1A] px-5 pb-5 pt-4">
          <div className="flex items-center justify-between">
            <span className="neo-card-sm neo-tag-lime inline-flex items-center gap-1.5 rounded-full px-3 py-1 font-mono text-[10px] font-black tracking-widest">
              <Crown className="h-3.5 w-3.5" />
              PINCUT+ PASS
            </span>
            <button
              type="button"
              onClick={onClose}
              className="neo-btn-sm flex h-8 w-8 items-center justify-center rounded-full bg-white"
              aria-label="Đóng"
            >
              <X className="h-4 w-4" />
            </button>
          </div>

          <h2 className="mt-3 text-xl font-extrabold tracking-tight">
            Trình bày tấm ảnh photobooth đẳng cấp hơn
          </h2>
          <p className="mt-1 text-xs leading-relaxed text-zinc-800">
            Bản thường đã đủ trọn vẹn cho nhu cầu chụp mỗi ngày. Nâng cấp PINCUT+ khi bạn muốn bộ
            khung, nền tường và chất lượng in độc bản.
          </p>
        </div>

        <div className="space-y-4 px-5 pb-6 pt-4">
          {/* VIP Highlights */}
          <div className="space-y-2.5">
            <p className="font-mono text-[10px] font-black uppercase tracking-widest">
              ĐẶC QUYỀN VIP · 39.000đ / THÁNG
            </p>
            {VIP_FEATURES.map(({ icon: Icon, title, desc }, index) => (
              <div
                key={title}
                className="neo-card-white flex items-start gap-3 rounded-2xl p-3"
              >
                <div className={`flex h-9 w-9 shrink-0 items-center justify-center rounded-xl border-[1.5px] border-[#1A1A1A] ${
                  ['bg-[#D9F259]', 'bg-[#7DD3E8]', 'bg-[#FFE135]', 'bg-[#FF6B5B]'][index]
                }`}>
                  <Icon className="h-4.5 w-4.5" />
                </div>
                <div>
                  <p className="text-xs font-extrabold">{title}</p>
                  <p className="mt-0.5 text-[11px] leading-snug text-zinc-600">{desc}</p>
                </div>
              </div>
            ))}
          </div>

          {/* Honest Free Tier Card */}
          <div className="neo-card-sm neo-tag-lime rounded-2xl p-3.5">
            <p className="mb-2 font-mono text-[10px] font-black uppercase tracking-widest">
              BẢN THƯỜNG (MIỄN PHÍ TRỌN ĐỜI)
            </p>
            <ul className="space-y-1.5">
              {FREE_FEATURES.map((item) => (
                <li key={item} className="flex items-start gap-2 text-[11px] text-zinc-800">
                  <Check className="mt-0.5 h-3.5 w-3.5 shrink-0" />
                  <span>{item}</span>
                </li>
              ))}
            </ul>
          </div>

          {/* Interactive Demo Toggle */}
          <div className="space-y-2 pt-1">
            <button
              type="button"
              onClick={onToggleVip}
              className={`neo-btn flex w-full items-center justify-center gap-2 rounded-2xl px-3 py-3.5 text-xs font-extrabold ${
                isVip ? 'bg-white' : 'neo-bg-accent'
              }`}
            >
              <Sparkles className="h-4 w-4" />
              {isVip
                ? 'Đang bật VIP (Chạm để chuyển về bản Thường)'
                : 'Bật chế độ VIP dùng thử ngay (Demo)'}
            </button>
            <p className="text-center text-[10px] text-zinc-600">
              Nút chuyển nhanh giúp bạn test toàn bộ tính năng bản Thường & VIP trên giao diện này.
            </p>
          </div>
        </div>
      </div>
    </div>
  );
};
