import 'package:flutter/material.dart';

import '../theme/neo.dart';
import 'photo_image.dart';

/// Hộp viền đen + bóng đổ cứng (neo-card / neo-card-sm / neo-card-white)
class NeoBox extends StatelessWidget {
  final Widget? child;
  final Color color;
  final double radius;
  final BorderRadius? borderRadius;
  final double borderWidth;
  final double shadow;
  final EdgeInsetsGeometry? padding;
  final Gradient? gradient;
  final double? width;
  final double? height;
  final bool dashed;

  const NeoBox({
    super.key,
    this.child,
    this.color = Neo.card,
    this.radius = 16,
    this.borderRadius,
    this.borderWidth = 2,
    this.shadow = 3,
    this.padding,
    this.gradient,
    this.width,
    this.height,
    this.dashed = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? color : null,
        gradient: gradient,
        borderRadius: borderRadius ?? BorderRadius.circular(radius),
        border: borderWidth > 0 ? Border.all(color: Neo.ink, width: borderWidth) : null,
        boxShadow: shadow > 0 ? Neo.shadow(shadow) : null,
      ),
      child: child,
    );
  }
}

/// Nút xúc giác Neo-Brutalism: khi nhấn, nút "lún" xuống và mất bóng đổ.
class NeoButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final Gradient? gradient;
  final double radius;
  final double borderWidth;
  final double shadow;
  final EdgeInsetsGeometry padding;
  final double? width;
  final double? height;
  final String? tooltip;
  final double disabledOpacity;

  const NeoButton({
    super.key,
    required this.child,
    this.onTap,
    this.color = Neo.white,
    this.gradient,
    this.radius = 999,
    this.borderWidth = 1.6,
    this.shadow = 2,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    this.width,
    this.height,
    this.tooltip,
    this.disabledOpacity = 0.4,
  });

  /// Kích thước lớn (neo-btn)
  const NeoButton.big({
    super.key,
    required this.child,
    this.onTap,
    this.color = Neo.white,
    this.gradient,
    this.radius = 12,
    this.borderWidth = 2,
    this.shadow = 2.5,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    this.width,
    this.height,
    this.tooltip,
    this.disabledOpacity = 0.4,
  });

  @override
  State<NeoButton> createState() => _NeoButtonState();
}

class _NeoButtonState extends State<NeoButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final offset = _pressed ? widget.shadow * 0.8 : 0.0;
    Widget box = AnimatedContainer(
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOut,
      width: widget.width,
      height: widget.height,
      padding: widget.padding,
      transform: Matrix4.translationValues(offset, offset, 0),
      decoration: BoxDecoration(
        color: widget.gradient == null ? widget.color : null,
        gradient: widget.gradient,
        borderRadius: BorderRadius.circular(widget.radius),
        border: Border.all(color: Neo.ink, width: widget.borderWidth),
        boxShadow: _pressed || widget.shadow == 0 ? null : Neo.shadow(widget.shadow),
      ),
      child: Center(widthFactor: 1, heightFactor: 1, child: widget.child),
    );

    box = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      onTap: widget.onTap,
      child: Opacity(opacity: enabled ? 1 : widget.disabledOpacity, child: box),
    );

    if (widget.tooltip != null) {
      box = Tooltip(message: widget.tooltip!, child: box);
    }
    return MouseRegion(cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer, child: box);
  }
}

/// Nút tròn chỉ có icon
class NeoIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final Color color;
  final double size;
  final double iconSize;
  final String? tooltip;

  const NeoIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.color = Neo.white,
    this.size = 28,
    this.iconSize = 14,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return NeoButton(
      onTap: onTap,
      color: color,
      width: size,
      height: size,
      padding: EdgeInsets.zero,
      tooltip: tooltip,
      child: Icon(icon, size: iconSize, color: Neo.ink),
    );
  }
}

/// Nhãn nhỏ hình viên thuốc (tag / badge)
class NeoPill extends StatelessWidget {
  final Widget child;
  final Color color;
  final double borderWidth;
  final double shadow;
  final EdgeInsetsGeometry padding;
  final double radius;

  const NeoPill({
    super.key,
    required this.child,
    this.color = Neo.white,
    this.borderWidth = 1,
    this.shadow = 0,
    this.padding = const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
    this.radius = 999,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Neo.ink, width: borderWidth),
        boxShadow: shadow > 0 ? Neo.shadow(shadow) : null,
      ),
      child: child,
    );
  }
}

/// Hàng icon + chữ gọn
class IconText extends StatelessWidget {
  final IconData? icon;
  final String text;
  final TextStyle style;
  final double iconSize;
  final double gap;
  final bool iconAfter;
  final IconData? trailing;

  const IconText({
    super.key,
    this.icon,
    required this.text,
    required this.style,
    this.iconSize = 14,
    this.gap = 4,
    this.iconAfter = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final color = style.color ?? Neo.ink;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: iconSize, color: color), SizedBox(width: gap)],
        Flexible(child: Text(text, style: style, overflow: TextOverflow.ellipsis, maxLines: 1)),
        if (trailing != null) ...[SizedBox(width: gap), Icon(trailing, size: iconSize, color: color)],
      ],
    );
  }
}

/// Ảnh đại diện tròn có viền đen
class NeoAvatar extends StatelessWidget {
  final String src;
  final double size;
  final double borderWidth;
  final double shadow;
  final Widget? badge;

  const NeoAvatar({
    super.key,
    required this.src,
    this.size = 32,
    this.borderWidth = 1.6,
    this.shadow = 0,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final avatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Neo.white,
        border: Border.all(color: Neo.ink, width: borderWidth),
        boxShadow: shadow > 0 ? Neo.shadow(shadow) : null,
      ),
      child: ClipOval(child: PhotoImage(src, fit: BoxFit.cover)),
    );
    if (badge == null) return avatar;
    return Stack(clipBehavior: Clip.none, children: [
      avatar,
      Positioned(right: -2, bottom: -2, child: badge!),
    ]);
  }
}

/// Huy hiệu vương miện VIP nhỏ ở góc avatar
class VipBadge extends StatelessWidget {
  final double size;
  final Color? color;
  final IconData icon;
  const VipBadge({super.key, this.size = 14, this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color ?? context.retro.accent,
        border: Border.all(color: Neo.ink, width: 1),
      ),
      child: Icon(icon, size: size * 0.58, color: Neo.ink),
    );
  }
}

/// Thanh phân đoạn (segmented control) dùng chung cho tab trong modal
class NeoSegmented<T> extends StatelessWidget {
  final List<(T, String, IconData?)> items;
  final T value;
  final ValueChanged<T> onChanged;
  final Color background;
  final TextStyle? style;

  const NeoSegmented({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.background = Neo.white,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    final accent = context.retro.accent;
    return NeoBox(
      color: background,
      radius: 12,
      borderWidth: 1.8,
      shadow: 2,
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          for (final (id, label, icon) in items)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(id),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
                    decoration: BoxDecoration(
                      color: id == value ? accent : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: id == value ? Neo.ink : Colors.transparent, width: 1),
                    ),
                    child: Center(
                      child: IconText(
                        icon: icon,
                        text: label,
                        iconSize: 13,
                        style: (style ?? Neo.sans(size: 10.5, weight: FontWeight.w800))
                            .copyWith(color: id == value ? Neo.ink : Neo.zinc700),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Bảng trượt từ dưới lên (bottom sheet) có nền mờ — dùng cho các modal
class NeoSheet extends StatelessWidget {
  final Widget child;
  final VoidCallback onDismiss;
  final double maxHeightFactor;

  const NeoSheet({super.key, required this.child, required this.onDismiss, this.maxHeightFactor = 0.94});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(onTap: onDismiss, child: Container(color: Neo.ink.withValues(alpha: 0.5))),
          ),
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: LayoutBuilder(
                builder: (context, c) => Align(
                  alignment: Alignment.bottomCenter,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 1, end: 0),
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    builder: (context, t, child) =>
                        Transform.translate(offset: Offset(0, t * 120), child: Opacity(opacity: 1 - t, child: child)),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: c.maxHeight * maxHeightFactor),
                      child: NeoBox(
                        radius: 22,
                        padding: EdgeInsets.zero,
                        child: ClipRRect(borderRadius: BorderRadius.circular(20), child: child),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Toast thông báo hình viên thuốc màu tag
class NeoToast extends StatelessWidget {
  final String message;
  final double radius;
  const NeoToast({super.key, required this.message, this.radius = 999});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Transform.scale(scale: 0.9 + 0.1 * t, child: Opacity(opacity: t.clamp(0, 1), child: child)),
      child: NeoBox(
        color: context.retro.tag,
        radius: radius,
        borderWidth: 1.6,
        shadow: 2,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        child: Text(message, textAlign: TextAlign.center, style: Neo.sans(size: 12, weight: FontWeight.w800)),
      ),
    );
  }
}

/// Ô nhập văn bản kiểu Neo
class NeoTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextStyle? style;
  final bool autofocus;
  final TextCapitalization capitalization;

  const NeoTextField({
    super.key,
    required this.controller,
    required this.hint,
    this.maxLength,
    this.onChanged,
    this.onSubmitted,
    this.style,
    this.autofocus = false,
    this.capitalization = TextCapitalization.none,
  });

  @override
  Widget build(BuildContext context) {
    final s = style ?? Neo.sans(size: 12, weight: FontWeight.w500);
    return TextField(
      controller: controller,
      maxLength: maxLength,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      autofocus: autofocus,
      textCapitalization: capitalization,
      style: s,
      cursorColor: Neo.ink,
      decoration: InputDecoration(
        isDense: true,
        counterText: '',
        border: InputBorder.none,
        hintText: hint,
        hintStyle: s.copyWith(color: Neo.zinc500),
        contentPadding: const EdgeInsets.symmetric(vertical: 6),
      ),
    );
  }
}
