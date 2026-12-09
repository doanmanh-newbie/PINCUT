# Nhật ký tiến độ PINCUT

> File này ghi lại **đã làm gì, đang ở đâu, còn gì phải làm**. Ai vào dự án sau hãy đọc từ trên xuống.
> Mỗi khi xong một bước, thêm một mục mới vào phần "Nhật ký" và cập nhật "Trạng thái hiện tại".

## Trạng thái hiện tại (cập nhật 2026-12-09)

| Hạng mục | Trạng thái |
| --- | --- |
| App Flutter (`pincut_flutter/`) — giao diện đầy đủ 3 tab + 5 modal | ✅ Xong, chạy bằng **dữ liệu mẫu trong bộ nhớ** |
| Database Supabase (bảng, RLS, kho ảnh) | ✅ Đã tạo trên project `maxqacuulrlfagyrytcj` |
| App nối với Supabase (đăng nhập, lưu dữ liệu thật) | ⏳ Đang làm |
| Firebase (`pincut-6eb5d`) — Hosting cho bản web | ⛔ Chờ: Firebase CLI trên máy đang đăng nhập tài khoản khác, không thấy project này |
| Phát hành Google Play | ⬜ Chưa làm (cần tên miền → applicationId, keystore, tài khoản Play Console) |
| Thanh toán VIP thật | ⬜ Chưa làm (hiện vẫn là nút "Bật VIP dùng thử (Demo)") |

## Thông tin dự án

| Mục | Giá trị |
| --- | --- |
| GitHub | https://github.com/doanmanh-newbie/PINCUT (public) |
| Supabase | project `maxqacuulrlfagyrytcj` — URL `https://maxqacuulrlfagyrytcj.supabase.co` |
| Firebase | project `pincut-6eb5d` |
| applicationId Android | `app.pincut.pincut` (**tạm** — đổi trước khi lên Play Store, sau đó không đổi được) |
| Flutter / Dart | 3.47.5 / 3.13.4 |

Khoá **publishable/anon** của Supabase được phép nằm trong code app (thiết kế để công khai, bảo vệ bằng RLS).
**Không bao giờ** đưa khoá `service_role`, keystore Android hay `key.properties` lên repo (đã chặn trong `.gitignore`).

## Cấu trúc code Flutter

```
pincut_flutter/lib/
  main.dart, app.dart          # khởi động + AppShell (header, 3 tab, dock, toast, modal, toàn bộ state)
  models/booth.dart            # kiểu dữ liệu (UserProfile, PhotoStrip, ...)
  data/booth_presets.dart      # khung, bộ lọc, layout, ghim, nền tường, theme Retro
  data/mock_data.dart          # dữ liệu mẫu (sẽ thay bằng Supabase)
  theme/neo.dart               # màu + font Soft Neo-Brutalism, RetroTheme
  widgets/                     # NeoButton/NeoBox..., PhotoStripCard, nền tường, QR
  screens/                     # BoothCameraView (Chụp), WallView (Tường), FriendsRibbonView (Bạn bè)
  modals/                      # PrintStudio, StripInspector, FriendsQr, Settings, Vip
  utils/                       # css_filter (bộ lọc màu), strip_exporter (PNG/GIF), file_saver (web/mobile)
```

## Database Supabase (tóm tắt)

File gốc: `supabase/migrations/`.

- `profiles` — tự tạo khi đăng ký (trigger `handle_new_user`). Người dùng **không tự sửa được `is_vip`**.
- `friendships` — 2 chiều, tạo qua hàm `add_friend(username)`.
- `strips` + `strip_recipients` + `strip_tags` — dải ảnh, người nhận riêng, bạn được gắn thẻ (x, y theo %).
- `wall_positions` — vị trí kéo thả trên tường của từng người.
- `reactions`, `notes` — cảm xúc, lời nhắn mặt sau.
- Quyền xem dải ảnh (`can_view_strip`): chủ ảnh, người nhận, người được gắn thẻ, hoặc bạn bè nếu đăng "Mọi bạn bè".
- VIP kiểm tra ở server bằng trigger: layout 2×3/Polaroid, khung/bộ lọc/ghim `vip-*`, nền tường `vip-*`, gắn thẻ bạn.
- Storage: bucket `strips` (riêng tư, chỉ đọc ảnh của dải mình được xem), `avatars` (công khai). Đường dẫn `<user_id>/<file>`.

## Nhật ký

### 2026-12-08 — Chuyển từ Figma Make (React) sang Flutter
- Viết lại toàn bộ 6.500 dòng React sang Flutter, giữ nguyên chữ tiếng Việt và dữ liệu mẫu.
- Bộ lọc màu CSS → ma trận màu (`utils/css_filter.dart`), SVG ruy băng → CustomPainter.
- Camera thật bằng gói `camera`, chế độ Studio Ảo khi không có camera; chọn ảnh bằng `image_picker`.

### 2026-12-09 — Hoàn thiện Giai đoạn 1
- Sửa khung ngắm (ảnh phủ kín, bỏ lớp mờ trắng của vòng sáng).
- Lưu ảnh PNG: web tải xuống trình duyệt, Android lưu vào album "PINCUT" (`utils/file_saver*.dart`).
- "Lưu Video BTS" xuất **ảnh động GIF** (chưa phải video thật).
- Đóng gói 4 font vào `assets/fonts/` (bỏ gói `google_fonts`, chạy được khi mất mạng).

### 2026-12-09 — Dựng backend Supabase
- Tạo schema + RLS + storage (`supabase/migrations/20261209000000_pincut_core.sql`).
- Siết quyền gọi hàm (`20261209000100_lock_function_grants.sql`).
- Còn 1 cảnh báo bảo mật có sẵn từ trước, không phải của PINCUT: hàm `public.rls_auto_enable()` gọi được qua API — nên xem lại trong Supabase Dashboard.

### 2026-12-09 — Đưa code lên GitHub
- Repo gồm: bản thiết kế React gốc (thư mục gốc), app Flutter (`pincut_flutter/`), migration Supabase, tài liệu.

## Việc tiếp theo

1. Nối app Flutter với Supabase: đăng nhập, tải/lưu hồ sơ, bạn bè, dải ảnh, ảnh lên Storage, cảm xúc, lời nhắn.
2. Firebase Hosting cho bản web — cần đăng nhập Firebase CLI bằng tài khoản sở hữu `pincut-6eb5d` (`firebase login:add`).
3. Chốt tên miền → đổi applicationId, tạo keystore, đăng ký Google Play Console.
4. Thanh toán VIP (Google Play Billing / cổng thanh toán web) + cập nhật `is_vip` từ server.
5. Video BTS thật (`camera.startVideoRecording` + `video_player`).
