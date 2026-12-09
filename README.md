# PINCUT

xóa sổ locket — Photobooth Wall cho hội bạn thân: chụp dải ảnh 4-cut, ghim lên tường, gửi riêng cho bạn qua dây ảnh ruy băng.

> 📒 **Tiến độ & ghi chú bàn giao:** xem [docs/TIEN_DO.md](docs/TIEN_DO.md) — đọc file này trước khi bắt tay vào làm.

## Cấu trúc

| Thư mục | Nội dung |
| --- | --- |
| `pincut_flutter/` | **App chính** — Flutter/Dart cho Android, iOS và Web |
| `src/`, `public/` | Bản thiết kế gốc từ Figma Make (React + Vite + Tailwind), dùng làm tham chiếu giao diện |
| `supabase/migrations/` | Schema database Supabase (bảng, phân quyền RLS, kho ảnh) |

## Chạy app Flutter

```bash
cd pincut_flutter
flutter pub get
flutter run            # thiết bị Android / iOS đang kết nối
flutter run -d chrome  # bản web
```

## Build phát hành

```bash
flutter build appbundle --release   # Android (.aab cho Google Play)
flutter build web --release         # Web (thư mục build/web)
```

## Công nghệ

- Flutter 3.47, Dart 3.13
- Supabase: đăng nhập, Postgres + Row Level Security, Storage
- Font đóng gói sẵn: Be Vietnam Pro, Bricolage Grotesque, Space Mono, Patrick Hand (SIL OFL)
