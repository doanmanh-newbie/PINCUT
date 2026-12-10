import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/booth_presets.dart';
import '../models/booth.dart';
import '../theme/neo.dart';
import '../widgets/neo_widgets.dart';
import '../widgets/wall_background.dart';

/// Cài đặt & bảng màu Retro (chuyển từ SettingsModal.tsx)
class SettingsModal extends StatelessWidget {
  final UserProfile currentUser;
  final AppRetroThemeId retroTheme;
  final ValueChanged<AppRetroThemeId> onSelectRetroTheme;
  final ValueChanged<WallThemeId> onChangeWallTheme;
  final VoidCallback onOpenVip;
  final VoidCallback onClose;

  /// null = chế độ demo (ẩn nút đăng xuất)
  final VoidCallback? onSignOut;

  /// Đổi ảnh đại diện (chọn ảnh trong máy)
  final VoidCallback? onChangeAvatar;

  /// Xoá vĩnh viễn tài khoản; null = chế độ demo (ẩn nút)
  final VoidCallback? onDeleteAccount;

  const SettingsModal({
    this.onSignOut,
    this.onChangeAvatar,
    this.onDeleteAccount,
    super.key,
    required this.currentUser,
    required this.retroTheme,
    required this.onSelectRetroTheme,
    required this.onChangeWallTheme,
    required this.onOpenVip,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final retro = context.retro;
    return NeoSheet(
      onDismiss: onClose,
      maxHeightFactor: 0.92,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Tiêu đề Retro
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: retro.accent,
              border: const Border(bottom: BorderSide(color: Neo.ink, width: 2)),
            ),
            child: Row(
              children: [
                const NeoBox(
                  width: 32,
                  height: 32,
                  color: Colors.white,
                  radius: 12,
                  borderWidth: 1.6,
                  shadow: 2,
                  child: Icon(LucideIcons.settings, size: 16, color: Neo.ink),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Cài đặt & Màu Retro', style: Neo.display(size: 16, height: 1.2)),
                      Opacity(
                        opacity: 0.8,
                        child: Text('PINCUT SOFT NEO-BRUTALISM', style: Neo.mono(size: 9.5, letterSpacing: 0.5)),
                      ),
                    ],
                  ),
                ),
                NeoIconButton(icon: LucideIcons.x, size: 32, iconSize: 16, tooltip: 'Đóng cài đặt', onTap: onClose),
              ],
            ),
          ),

          Flexible(
            child: Container(
              color: Neo.surface,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Mục 1: Bảng màu ứng dụng Retro
                    Row(
                      children: [
                        const Icon(LucideIcons.palette, size: 14, color: Neo.ink),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text('KHUNG MÀU ỨNG DỤNG RETRO', style: Neo.mono(size: 10, letterSpacing: 0.5)),
                        ),
                        NeoPill(
                          color: retro.tag,
                          borderWidth: 1.4,
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          child: Text('4 BẢNG MÀU', style: Neo.mono(size: 9)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.45,
                      children: [
                        for (final item in appRetroThemes)
                          _ThemeCard(
                            item: item,
                            active: retroTheme == item.id,
                            onTap: () => onSelectRetroTheme(item.id),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Mục 2: Chọn nền tường nhanh
                    NeoBox(
                      color: Colors.white,
                      radius: 16,
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('NỀN TƯỜNG CÁ NHÂN', style: Neo.mono(size: 10, color: Neo.zinc700, letterSpacing: 0.5)),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final wt in wallThemes)
                                NeoButton(
                                  onTap: () {
                                    if (wt.isVip && !currentUser.isVip) {
                                      onOpenVip();
                                      return;
                                    }
                                    onChangeWallTheme(wt.id);
                                  },
                                  color: currentUser.wallTheme == wt.id ? retro.accent : Neo.card,
                                  radius: 8,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 10,
                                        height: 10,
                                        decoration: BoxDecoration(
                                          color: wt.swatch,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: Neo.ink, width: 1),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(wt.label, style: Neo.sans(size: 10.5, weight: FontWeight.w800)),
                                      if (wt.isVip) ...[
                                        const SizedBox(width: 4),
                                        const Icon(LucideIcons.crown, size: 10, color: Neo.ink),
                                      ],
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Mục 3: Hồ sơ & thẻ PINCUT+
                    NeoBox(
                      color: Colors.white,
                      radius: 16,
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          // Chạm vào ảnh để đổi ảnh đại diện
                          Tooltip(
                            message: 'Đổi ảnh đại diện',
                            child: GestureDetector(
                              onTap: onChangeAvatar,
                              child: MouseRegion(
                                cursor: onChangeAvatar != null ? SystemMouseCursors.click : MouseCursor.defer,
                                child: NeoAvatar(
                                  src: currentUser.avatar,
                                  size: 44,
                                  shadow: 2,
                                  badge: onChangeAvatar == null
                                      ? null
                                      : VipBadge(size: 18, color: retro.accent2, icon: LucideIcons.camera),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        currentUser.name,
                                        overflow: TextOverflow.ellipsis,
                                        style: Neo.display(size: 14),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: NeoPill(
                                        color: retro.tag,
                                        child: Text(
                                          '@${currentUser.username}',
                                          overflow: TextOverflow.ellipsis,
                                          style: Neo.mono(size: 8.5),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  currentUser.isVip ? 'Đang bật PINCUT+ VIP' : 'Gói Miễn Phí',
                                  style: Neo.sans(size: 11, weight: FontWeight.w600, color: Neo.zinc600),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          NeoButton(
                            onTap: () {
                              onClose();
                              onOpenVip();
                            },
                            color: retro.accent2,
                            radius: 10,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            child: IconText(
                              icon: LucideIcons.sparkles,
                              iconSize: 12,
                              text: currentUser.isVip ? 'VIP' : 'Nâng cấp',
                              style: Neo.sans(size: 11, weight: FontWeight.w800),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (onSignOut != null) ...[
                      const SizedBox(height: 16),
                      NeoButton.big(
                        onTap: () {
                          onClose();
                          onSignOut!();
                        },
                        radius: 14,
                        child: IconText(
                          icon: LucideIcons.logOut,
                          text: 'Đăng xuất',
                          style: Neo.sans(size: 12, weight: FontWeight.w800),
                        ),
                      ),
                    ],
                    if (onDeleteAccount != null) ...[
                      const SizedBox(height: 10),
                      Center(
                        child: TextButton.icon(
                          onPressed: () => _confirmDelete(context),
                          icon: const Icon(LucideIcons.trash2, size: 14, color: Color(0xFFB42318)),
                          label: Text(
                            'Xoá tài khoản',
                            style: Neo.sans(size: 11.5, weight: FontWeight.w700, color: const Color(0xFFB42318)),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

extension on SettingsModal {
  /// Hộp thoại xác nhận xoá tài khoản: phải gõ đúng username mới bật được nút xoá
  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => _DeleteAccountDialog(username: currentUser.username),
    );
    if (confirmed == true) onDeleteAccount?.call();
  }
}

/// Tự quản lý ô nhập để không bị huỷ trong lúc hộp thoại đang chạy hiệu ứng đóng
class _DeleteAccountDialog extends StatefulWidget {
  final String username;
  const _DeleteAccountDialog({required this.username});

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final ctrl = TextEditingController();

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctx = context;
    final setLocal = setState;
    final username = widget.username;
    final ok = ctrl.text.trim().toLowerCase().replaceFirst('@', '') == username;
    return Builder(
      builder: (_) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(24),
          child: NeoBox(
            radius: 20,
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(LucideIcons.triangleAlert, size: 18, color: Color(0xFFB42318)),
                    const SizedBox(width: 8),
                    Text('Xoá tài khoản vĩnh viễn?', style: Neo.display(size: 15)),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Toàn bộ dải ảnh, ảnh đã tải lên, bạn bè, cảm xúc và lời nhắn của @$username '
                  'sẽ bị xoá và không thể khôi phục.',
                  style: Neo.sans(size: 12, color: Neo.zinc700, height: 1.45),
                ),
                const SizedBox(height: 12),
                Text('Gõ username của bạn để xác nhận:', style: Neo.sans(size: 11.5, weight: FontWeight.w700)),
                const SizedBox(height: 6),
                NeoBox(
                  color: Colors.white,
                  radius: 12,
                  borderWidth: 1.6,
                  shadow: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                  child: NeoTextField(
                    controller: ctrl,
                    hint: username,
                    onChanged: (_) => setLocal(() {}),
                    style: Neo.mono(size: 12),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: NeoButton.big(
                        onTap: () => Navigator.of(ctx).pop(false),
                        child: Text('Huỷ', style: Neo.sans(size: 12, weight: FontWeight.w800)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: NeoButton.big(
                        onTap: ok ? () => Navigator.of(ctx).pop(true) : null,
                        color: const Color(0xFFFF6B5B),
                        child: Text('Xoá vĩnh viễn', style: Neo.sans(size: 12, weight: FontWeight.w900)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ThemeCard extends StatelessWidget {
  final AppRetroThemePreset item;
  final bool active;
  final VoidCallback onTap;

  const _ThemeCard({required this.item, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    Widget dot(Color c, {bool square = false}) => Container(
      width: 14,
      height: 14,
      margin: const EdgeInsets.only(right: 4),
      decoration: BoxDecoration(
        color: c,
        shape: square ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: square ? BorderRadius.circular(4) : null,
        border: Border.all(color: Neo.ink, width: 1),
      ),
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: active ? Neo.ink : Colors.transparent, width: 2),
      ),
      padding: const EdgeInsets.all(1.5),
      child: NeoButton.big(
        onTap: onTap,
        color: active ? Colors.white : Neo.card,
        radius: 14,
        padding: EdgeInsets.zero,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Banner xem trước khung chấm bi Retro
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: item.backdrop,
                    border: const Border(bottom: BorderSide(color: Neo.ink, width: 1.8)),
                  ),
                  child: Stack(
                    children: [
                      const Positioned.fill(
                        child: CustomPaint(painter: DotPatternPainter(dot: Neo.ink, radius: 1.1, spacing: 12)),
                      ),
                      Center(
                        child: FractionallySizedBox(
                          widthFactor: 0.84,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Neo.card,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Neo.ink, width: 1.5),
                              boxShadow: Neo.shadow(2),
                            ),
                            child: Row(
                              children: [
                                dot(item.accent, square: true),
                                dot(item.accent2),
                                dot(item.tag),
                                const Spacer(),
                                if (active)
                                  Container(
                                    width: 18,
                                    height: 18,
                                    decoration: const BoxDecoration(color: Neo.ink, shape: BoxShape.circle),
                                    child: const Icon(LucideIcons.check, size: 10, color: Colors.white),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.label, style: Neo.display(size: 12, height: 1.2)),
                    const SizedBox(height: 2),
                    Text(
                      item.subtitle,
                      style: Neo.mono(size: 9.5, weight: FontWeight.w400, color: Neo.zinc600),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
