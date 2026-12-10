/// Cấu hình Supabase cho PINCUT.
///
/// Khoá dưới đây là khoá **publishable** (công khai theo thiết kế của Supabase):
/// mọi quyền truy cập dữ liệu được bảo vệ bằng Row Level Security trong database.
/// TUYỆT ĐỐI không đặt khoá `service_role` vào app.
///
/// Có thể ghi đè khi build: --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_KEY=...
class SupabaseConfig {
  static const url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://maxqacuulrlfagyrytcj.supabase.co',
  );

  static const publishableKey = String.fromEnvironment(
    'SUPABASE_KEY',
    defaultValue: 'sb_publishable_DHUEL6VcjwHrlDmbYPtAgg_U7ayq1H3',
  );

  /// Bucket ảnh dải photobooth (riêng tư, đọc qua URL ký tạm thời)
  static const stripsBucket = 'strips';

  /// Bucket ảnh đại diện (công khai đọc)
  static const avatarsBucket = 'avatars';

  /// Thời hạn URL ký để hiển thị ảnh (giây)
  static const signedUrlTtl = 60 * 60 * 24 * 7;
}
