import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/booth_presets.dart';
import '../models/booth.dart';
import '../theme/neo.dart';
import '../widgets/neo_widgets.dart';
import '../widgets/photo_strip_card.dart';
import '../widgets/wall_background.dart';

enum _RibbonFilter { all, private }

class _Palette {
  final Color main;
  const _Palette(this.main);
}

const _ribbonPalettes = [
  _Palette(Color(0xFFFF5A4A)),
  _Palette(Color(0xFF3A639C)),
  _Palette(Color(0xFF2F8B67)),
  _Palette(Color(0xFFD99626)),
  _Palette(Color(0xFF8C54A8)),
];

String _formatShortDate(String dateStamp) {
  // '2025.05.14' -> '14.05'
  final parts = dateStamp.split('.');
  return parts.length == 3 ? '${parts[2]}.${parts[1]}' : dateStamp;
}

class _FriendRow {
  final UserProfile friend;
  final _Palette palette;
  final List<PhotoStrip> related;
  final bool hasPrivateForMe;
  _FriendRow(this.friend, this.palette, this.related, this.hasPrivateForMe);
}

/// Dây ảnh ruy băng theo từng bạn (chuyển từ FriendsRibbonView.tsx)
class FriendsRibbonView extends StatefulWidget {
  final UserProfile currentUser;
  final List<UserProfile> friends;
  final List<PhotoStrip> strips;
  final ValueChanged<PhotoStrip> onInspectStrip;
  final ValueChanged<String> onVisitWall;
  final ValueChanged<String> onShootForFriend;

  const FriendsRibbonView({
    super.key,
    required this.currentUser,
    required this.friends,
    required this.strips,
    required this.onInspectStrip,
    required this.onVisitWall,
    required this.onShootForFriend,
  });

  @override
  State<FriendsRibbonView> createState() => _FriendsRibbonViewState();
}

class _FriendsRibbonViewState extends State<FriendsRibbonView> {
  _RibbonFilter _filter = _RibbonFilter.all;

  List<_FriendRow> _buildRows() {
    final me = widget.currentUser.id;
    final rows = <_FriendRow>[];
    for (var idx = 0; idx < widget.friends.length; idx++) {
      final friend = widget.friends[idx];
      final palette = _ribbonPalettes[idx % _ribbonPalettes.length];
      final related = widget.strips.where((s) {
        final isFriendOwner = s.ownerId == friend.id;
        final isMeOwner = s.ownerId == me;
        final taggedMe = s.taggedFriends.any((t) => t.userId == me);
        final taggedFriend = s.taggedFriends.any((t) => t.userId == friend.id);
        final sentToMe = s.recipientIds?.contains(me) ?? false;
        final sentToFriend = s.recipientIds?.contains(friend.id) ?? false;
        if (isFriendOwner) {
          if (s.visibility == StripVisibility.selected) return sentToMe || taggedMe;
          return true;
        }
        return isMeOwner && (sentToFriend || taggedFriend);
      }).toList()
        ..sort((a, b) => b.dateStamp.compareTo(a.dateStamp));

      final hasPrivate = related.any((s) =>
          s.visibility == StripVisibility.selected &&
          ((s.recipientIds?.contains(me) ?? false) || (s.recipientIds?.contains(friend.id) ?? false)));
      rows.add(_FriendRow(friend, palette, related, hasPrivate));
    }
    final filtered = rows.where((r) => _filter == _RibbonFilter.all || r.hasPrivateForMe).toList();
    filtered.sort((a, b) {
      final ad = a.related.isEmpty ? '' : a.related.first.dateStamp;
      final bd = b.related.isEmpty ? '' : b.related.first.dateStamp;
      return bd.compareTo(ad);
    });
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final retro = context.retro;
    final rows = _buildRows();

    return WallSurface(
      theme: WallThemeId.plaster,
      child: Column(children: [
        // Thanh tiêu đề một dòng
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: const BoxDecoration(
            color: Neo.card,
            border: Border(bottom: BorderSide(color: Neo.ink, width: 2)),
          ),
          child: Row(children: [
            Expanded(child: Text('Dây ảnh bạn bè', style: Neo.display(size: 14, letterSpacing: -0.2))),
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Neo.ink, width: 1.5),
                boxShadow: Neo.shadow(1.5),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                for (final (id, label) in const [(_RibbonFilter.all, 'Tất cả'), (_RibbonFilter.private, 'Riêng tư')])
                  GestureDetector(
                    onTap: () => setState(() => _filter = id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                      decoration: BoxDecoration(
                        color: _filter == id ? retro.accent : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: _filter == id ? Neo.ink : Colors.transparent, width: 1.3),
                      ),
                      child: Text(label,
                          style: Neo.sans(size: 10, weight: FontWeight.w800, color: _filter == id ? Neo.ink : Neo.zinc600)),
                    ),
                  ),
              ]),
            ),
          ]),
        ),

        Expanded(
          child: rows.isEmpty
              ? ListView(padding: const EdgeInsets.fromLTRB(10, 32, 10, 16), children: [
                  NeoBox(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                    child: Column(children: [
                      const Icon(LucideIcons.sparkles, size: 28, color: Neo.ink),
                      const SizedBox(height: 8),
                      Text('Chưa có dây ảnh nào ở mục này', textAlign: TextAlign.center, style: Neo.sans(size: 14, weight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      Text(
                        'Chụp một dải ảnh mới và chọn gửi riêng cho bạn thân để treo lên dây ruy băng nhé!',
                        textAlign: TextAlign.center,
                        style: Neo.sans(size: 12, color: Neo.zinc600),
                      ),
                    ]),
                  ),
                ])
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 16),
                  itemCount: rows.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) => _RibbonWidget(
                    row: rows[i],
                    currentUserId: widget.currentUser.id,
                    onInspectStrip: widget.onInspectStrip,
                    onVisitWall: widget.onVisitWall,
                    onShootForFriend: widget.onShootForFriend,
                  ),
                ),
        ),
      ]),
    );
  }
}

class _RibbonWidget extends StatelessWidget {
  final _FriendRow row;
  final String currentUserId;
  final ValueChanged<PhotoStrip> onInspectStrip;
  final ValueChanged<String> onVisitWall;
  final ValueChanged<String> onShootForFriend;

  const _RibbonWidget({
    required this.row,
    required this.currentUserId,
    required this.onInspectStrip,
    required this.onVisitWall,
    required this.onShootForFriend,
  });

  @override
  Widget build(BuildContext context) {
    final retro = context.retro;
    final friend = row.friend;
    final palette = row.palette;
    final latestLabel = row.related.isEmpty ? 'Chưa có ảnh mới' : row.related.first.createdAtLabel;

    return NeoBox(
      radius: 16,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Column(children: [
          // Đầu widget: avatar + thao tác nhanh
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Neo.card,
              border: Border(bottom: BorderSide(color: Neo.ink.withValues(alpha: 0.15), width: 1.4)),
            ),
            child: Row(children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onVisitWall(friend.id),
                  child: Row(children: [
                    NeoAvatar(
                      src: friend.avatar,
                      size: 30,
                      shadow: 1.5,
                      badge: friend.isVip ? const VipBadge(icon: LucideIcons.crown) : null,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Flexible(
                            child: Text(friend.name,
                                overflow: TextOverflow.ellipsis, style: Neo.sans(size: 11.5, weight: FontWeight.w900, height: 1.2)),
                          ),
                          const SizedBox(width: 4),
                          NeoPill(color: retro.tag, child: Text('@${friend.username}', style: Neo.mono(size: 7.5))),
                        ]),
                        Text(
                          '${row.related.length} ảnh · $latestLabel',
                          overflow: TextOverflow.ellipsis,
                          style: Neo.sans(size: 9.5, weight: FontWeight.w600, color: Neo.zinc600, height: 1.2),
                        ),
                      ]),
                    ),
                  ]),
                ),
              ),
              NeoIconButton(
                icon: LucideIcons.arrowUpRight,
                size: 26,
                color: retro.accent2,
                tooltip: 'Xem tường của ${friend.name}',
                onTap: () => onVisitWall(friend.id),
              ),
            ]),
          ),

          // Dây ruy băng ngang với các dải ảnh treo
          Container(
            color: Neo.surface,
            padding: const EdgeInsets.only(bottom: 8, top: 2),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // Nút nơ neo bên trái
                Padding(
                  padding: const EdgeInsets.only(top: 11, right: 4),
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: palette.main,
                      shape: BoxShape.circle,
                      border: Border.all(color: Neo.ink, width: 1.5),
                      boxShadow: Neo.shadow(1),
                    ),
                    child: Center(
                      child: Container(width: 4, height: 4, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
                    ),
                  ),
                ),
                for (var i = 0; i < row.related.length; i++) _buildStripNode(context, row.related[i], i),
                // Đuôi ruy băng + nút thêm ảnh
                Transform.translate(
                  offset: const Offset(-6, 8),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CustomPaint(painter: _RibbonPainter(color: palette.main, dashedTail: true)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 14, right: 6),
                  child: Tooltip(
                    message: 'Nối thêm ảnh cùng ${friend.name}',
                    child: _DashedAddButton(onTap: () => onShootForFriend(friend.id), accent: retro.accent),
                  ),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildStripNode(BuildContext context, PhotoStrip strip, int sIdx) {
    final retro = context.retro;
    final palette = row.palette;
    final isPrivate = strip.visibility == StripVisibility.selected;
    final taggedMe = strip.taggedFriends.any((t) => t.userId == currentUserId);
    final tilt = sIdx.isEven ? -1.4 : 1.4;
    final outerWidth = getStripOuterWidth(strip.layout, strip.orientation, strip.isVideoClip, StripSize.ribbon);
    final nodeWidth = math.max(outerWidth, 46.0);

    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Đoạn ruy băng satin nối phần tử trước với dải này
      Transform.translate(
        offset: const Offset(-6, 8),
        child: SizedBox(width: 18, height: 18, child: CustomPaint(painter: _RibbonPainter(color: palette.main, sag: 11))),
      ),
      Transform.translate(
        offset: const Offset(-12, 0),
        child: SizedBox(
          width: nodeWidth,
          child: Stack(clipBehavior: Clip.none, children: [
            // Ruy băng chạy phía sau kẹp
            Positioned(
              left: 0,
              right: 0,
              top: 8,
              height: 18,
              child: CustomPaint(painter: _RibbonPainter(color: palette.main, sag: -7, vbW: 120, vbH: 26)),
            ),
            Column(children: [
              // Mốc ngày ghim trên ruy băng
              Container(
                margin: const EdgeInsets.only(bottom: 2),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0.5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Neo.ink, width: 1),
                  boxShadow: Neo.shadow(1),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 4, height: 4, decoration: BoxDecoration(color: palette.main, shape: BoxShape.circle)),
                  const SizedBox(width: 2),
                  Text(_formatShortDate(strip.dateStamp), style: Neo.mono(size: 7)),
                ]),
              ),
              // Kẹp gỗ nhỏ giữ dải ảnh
              Container(
                width: 8,
                height: 10,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8C58E),
                  borderRadius: BorderRadius.circular(2),
                  border: Border.all(color: Neo.ink, width: 1),
                  boxShadow: Neo.shadow(1),
                ),
              ),
              Transform.translate(
                offset: const Offset(0, -4),
                child: Transform.rotate(
                  angle: tilt * math.pi / 180,
                  child: SizedBox(
                    width: outerWidth,
                    child: PhotoStripCard(
                      strip: strip,
                      size: StripSize.ribbon,
                      showPin: false,
                      disableTilt: true,
                      onClick: () => onInspectStrip(strip),
                    ),
                  ),
                ),
              ),
              if (isPrivate || taggedMe)
                Row(mainAxisSize: MainAxisSize.min, children: [
                  if (isPrivate) _microPill(retro.accent2, LucideIcons.lock, 'Riêng'),
                  if (isPrivate && taggedMe) const SizedBox(width: 2),
                  if (taggedMe) _microPill(retro.tag, LucideIcons.tag, 'Bạn'),
                ]),
            ]),
          ]),
        ),
      ),
    ]);
  }

  Widget _microPill(Color color, IconData icon, String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0.5),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Neo.ink, width: 1),
          boxShadow: Neo.shadow(1),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 8, color: Neo.ink),
          const SizedBox(width: 2),
          Text(label, style: Neo.mono(size: 6.5)),
        ]),
      );
}

/// Đoạn ruy băng satin: viền đen + màu chính + đường chỉ trắng đứt nét
class _RibbonPainter extends CustomPainter {
  final Color color;
  final double sag;
  final double vbW;
  final double vbH;
  final bool dashedTail;

  const _RibbonPainter({required this.color, this.sag = 11, this.vbW = 60, this.vbH = 28, this.dashedTail = false});

  Path _curve(Size size, double y, double ctrlY) {
    final sx = size.width / vbW, sy = size.height / vbH;
    return Path()
      ..moveTo(0, y * sy)
      ..quadraticBezierTo(vbW / 2 * sx, ctrlY * sy, vbW * sx, y * sy);
  }

  void _dash(Canvas canvas, Path path, Paint paint, double dash, double gap) {
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, math.min(d + dash, m.length)), paint);
        d += dash + gap;
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final sy = size.height / vbH;
    if (dashedTail) {
      final p = Paint()
        ..color = color.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5 * sy
        ..strokeCap = StrokeCap.round;
      _dash(canvas, _curve(size, 14, 24), p, 4, 4);
      return;
    }
    final base = vbW == 60 ? 14.0 : 13.0;
    final ctrl = base + sag;
    canvas.drawPath(
      _curve(size, base + 1.5, ctrl + 1.5),
      Paint()
        ..color = Neo.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.4 * sy
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      _curve(size, base, ctrl),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4 * sy
        ..strokeCap = StrokeCap.round,
    );
    _dash(
      canvas,
      _curve(size, base, ctrl),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1 * sy,
      3,
      3,
    );
  }

  @override
  bool shouldRepaint(_RibbonPainter old) => old.color != color || old.sag != sag;
}

/// Nút "Thêm" viền đứt nét ở cuối dây ruy băng
class _DashedAddButton extends StatefulWidget {
  final VoidCallback onTap;
  final Color accent;
  const _DashedAddButton({required this.onTap, required this.accent});

  @override
  State<_DashedAddButton> createState() => _DashedAddButtonState();
}

class _DashedAddButtonState extends State<_DashedAddButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1,
        duration: const Duration(milliseconds: 120),
        child: CustomPaint(
          foregroundPainter: _DashedRRectPainter(),
          child: Container(
            width: 54,
            height: 112,
            decoration: BoxDecoration(color: _pressed ? Neo.card : Colors.white, borderRadius: BorderRadius.circular(12)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: widget.accent,
                  shape: BoxShape.circle,
                  border: Border.all(color: Neo.ink, width: 1.5),
                  boxShadow: Neo.shadow(1.5),
                ),
                child: const Icon(LucideIcons.plus, size: 12, color: Neo.ink),
              ),
              const SizedBox(height: 4),
              Text('Thêm', style: Neo.sans(size: 8, weight: FontWeight.w800)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)));
    final paint = Paint()
      ..color = Neo.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, math.min(d + 5, m.length)), paint);
        d += 9;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRRectPainter old) => false;
}
