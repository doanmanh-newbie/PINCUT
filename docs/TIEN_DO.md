# Nhật ký tiến độ PINCUT

> File này ghi lại **đã làm gì, đang ở đâu, còn gì phải làm**. Ai vào dự án sau hãy đọc từ trên xuống.
> Mỗi khi xong một bước, thêm một mục mới vào phần "Nhật ký" và cập nhật "Trạng thái hiện tại".

## Trạng thái hiện tại (cập nhật 2026-12-09)

| Hạng mục | Trạng thái |
| --- | --- |
| App Flutter (`pincut_flutter/`) — giao diện đầy đủ 3 tab + 5 modal | ✅ Xong |
| Database Supabase (bảng, RLS, kho ảnh) | ✅ Đã tạo trên project `maxqacuulrlfagyrytcj`, đã kiểm tra phân quyền |
| App nối với Supabase (đăng nhập, lưu dữ liệu thật) | ✅ Code xong — **chưa thử đăng ký/đăng nhập bằng tài khoản thật** (xem "Việc tiếp theo") |
| Firebase (`pincut-6eb5d`) — Hosting cho bản web | ✅ Đang chạy tại **https://pincut-6eb5d.web.app** |
| File APK Android (bản test) | ✅ `pincut_flutter/build/app/outputs/flutter-apk/app-release.apk` (76 MB) — ký bằng khoá debug, chỉ để cài thử, **không dùng để lên Play Store**; chưa thử trên máy thật |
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

### 2026-12-09 — Kiểm tra phân quyền Supabase
Giả lập 3 tài khoản (A, B là bạn; C là người lạ) bằng SQL, kết quả đúng thiết kế, sau đó đã xoá dữ liệu test:
- A thấy: dải "mọi bạn bè" của A + dải A gửi riêng C. B thấy: dải "mọi bạn bè" của A + dải riêng của B. C chỉ thấy dải được gửi cho C.
- Bị chặn: dùng khung VIP khi chưa VIP, tự bật `is_vip`, đổi nền tường VIP, đăng dải mạo danh người khác.
- Được phép: đổi nền tường thường, kết bạn qua `add_friend`.

### 2026-12-09 — Nối app Flutter với Supabase
- `lib/main.dart` khởi tạo Supabase rồi chạy `PincutApp(useBackend: true)`.
  `PincutApp()` mặc định (không tham số) = **chế độ demo** dùng dữ liệu mẫu — test dùng chế độ này.
- `lib/screens/auth_screen.dart`: đăng nhập / tạo tài khoản bằng email + mật khẩu (username, tên hiển thị lưu vào metadata → trigger tạo hồ sơ).
- `lib/data/pincut_repository.dart`: toàn bộ đọc/ghi Supabase.
  - Ảnh nén JPEG ≤1080px rồi tải lên bucket `strips` tại `<user_id>/<thời điểm>/<n>.jpg`; hiển thị qua URL ký 7 ngày.
  - Vị trí kéo thả & vị trí avatar gắn thẻ lưu sau khi dừng tay 600ms.
  - Lỗi server được dịch sang tiếng Việt (`friendlyError`).
- `lib/app.dart`: tải dữ liệu khi mở app, tự đồng bộ lại khi chuyển sang tab Tường / Bạn bè (tối đa 20 giây/lần), nút **Đăng xuất** trong Cài đặt.
- Nút "Bật VIP dùng thử (Demo)" ở bản thật chỉ báo "Thanh toán PINCUT+ đang hoàn thiện — sắp mở bán!" vì quyền VIP do server quản lý.
  **Cấp VIP thủ công để test:** chạy SQL `update public.profiles set is_vip = true where username = '<username>';` trong Supabase SQL Editor.
- Chưa có: đổi ảnh đại diện, realtime (cập nhật tức thì không cần chuyển tab), ghép ảnh 2+2 (collab) trên server.
- Đã kiểm tra trên bản web build: màn đăng nhập hiển thị đúng; đăng nhập sai trả về "Sai email hoặc mật khẩu." từ Supabase thật.
  `flutter analyze` sạch, `flutter test` qua.

### 2026-12-09 — Chuẩn bị Firebase Hosting
- `firebase.json` (phục vụ `pincut_flutter/build/web`, mọi đường dẫn về `index.html`, cache tài nguyên 7 ngày) + `.firebaserc` (project `pincut-6eb5d`).
- Chưa deploy: Firebase CLI trên máy dev đăng nhập tài khoản không có quyền vào `pincut-6eb5d`.

### 2026-12-10 — Deploy web lên Firebase Hosting
- `firebase deploy --only hosting --project pincut-6eb5d` → https://pincut-6eb5d.web.app (đã mở thử, màn đăng nhập hiển thị đúng).
- Deploy lại sau mỗi lần sửa code:
  ```bash
  cd pincut_flutter && flutter build web --release && cd ..
  firebase deploy --only hosting --project pincut-6eb5d
  ```

### 2026-12-10 — Build APK Android
- `flutter build apk --release` → `build/app/outputs/flutter-apk/app-release.apk` (76 MB, gồm cả 3 kiến trúc CPU).
  Muốn file nhỏ hơn (~25 MB/file): `flutter build apk --release --split-per-abi`, điện thoại hiện đại dùng bản `arm64-v8a`.
- Sửa 2 lỗi build:
  - Bỏ dòng quyền `WRITE_EXTERNAL_STORAGE` trong `AndroidManifest.xml` (trùng với khai báo của gói `gal`, gây lỗi gộp manifest).
  - Thêm `kotlin.incremental=false` vào `android/gradle.properties`: dự án ở ổ D: còn pub cache ở ổ C: khiến Kotlin
    không đóng được cache biên dịch tăng dần.
- APK đang ký bằng khoá debug của máy dev. Bản lên Play Store cần keystore riêng + `flutter build appbundle`.

### 2026-12-10 — Xoá tài khoản & đổi ảnh đại diện
- Migration `20261210000000_account_delete_avatar.sql`:
  - Hàm `delete_my_account()`: người dùng chỉ xoá được tài khoản **của chính mình**; xoá `auth.users` → hồ sơ, bạn bè,
    dải ảnh, gắn thẻ, vị trí tường, cảm xúc, lời nhắn tự xoá theo. Khách chưa đăng nhập không gọi được.
  - Quyền đọc thư mục `avatars/<uid>/` của chính mình (để dọn ảnh cũ).
- Đã kiểm tra bằng 2 tài khoản giả lập: A xoá → mọi dữ liệu của A mất, hồ sơ B còn nguyên; khách gọi hàm bị chặn. Đã dọn dữ liệu test.
- App (`PincutRepository`):
  - `updateAvatar()`: cắt vuông, nén 512×512 JPEG, tải lên `avatars/<uid>/avatar-<thời điểm>.jpg`, cập nhật
    `profiles.avatar_url`, xoá ảnh đại diện cũ.
  - `deleteAccount()`: xoá **toàn bộ file** trong `strips/<uid>/` và `avatars/<uid>/` qua Storage API
    (Supabase không cho xoá file bằng SQL) → gọi `delete_my_account` → xoá phiên trên máy.
- Cài đặt: chạm ảnh đại diện (có biểu tượng máy ảnh) để đổi; nút "Xoá tài khoản" mở hộp xác nhận, phải **gõ đúng username**
  mới bật được nút "Xoá vĩnh viễn". Bản demo không hiện nút xoá.
- Test mới `test/settings_modal_test.dart` (3 ca) — đã bắt và sửa lỗi ô nhập bị huỷ sớm khi đóng hộp thoại.
- Cảnh báo bảo mật Supabase còn lại là **chủ ý** (người đã đăng nhập cần gọi `add_friend`, `delete_my_account` và các hàm
  phân quyền; mỗi hàm tự kiểm tra `auth.uid()`). Riêng `rls_auto_enable()` có sẵn từ trước, không phải của PINCUT — nên xem lại.
- Chưa thử trên tài khoản thật (cần hộp thư thật để xác nhận email đăng ký).

## Việc tiếp theo

1. **Đặt Site URL cho Supabase Auth:** Supabase Dashboard → Authentication → URL Configuration →
   Site URL = `https://pincut-6eb5d.web.app`. Nếu không, link xác nhận trong email đăng ký sẽ trỏ về `localhost:3000`.
2. **Thử đăng ký tài khoản thật** trên web và APK: chụp, đăng ảnh, kết bạn, cảm xúc, lời nhắn.
3. Chốt tên miền → đổi applicationId, tạo keystore, đăng ký Google Play Console.
4. Thanh toán VIP (Google Play Billing / cổng thanh toán web) + cập nhật `is_vip` từ server (Edge Function xác minh hoá đơn).
5. Realtime cho cảm xúc/lời nhắn, collab 2+2, sửa tên hiển thị / tiểu sử trong Cài đặt.
6. Video BTS thật (`camera.startVideoRecording` + `video_player`).
