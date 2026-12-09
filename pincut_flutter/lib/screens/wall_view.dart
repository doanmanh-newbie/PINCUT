import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/booth_presets.dart';
import '../models/booth.dart';
import '../theme/neo.dart';
import '../widgets/neo_widgets.dart';
import '../widgets/photo_strip_card.dart';
import '../widgets/wall_background.dart';

enum _WallFilter { all, video, tagged }

double _cardWidth(PhotoStrip s) => getStripOuterWidth(s.layout, s.orientation, s.isVideoClip, StripSize.wall);

WallStripPosition _defaultWallPosition(int index) {
  final col = index % 2;
  final row = index ~/ 2;
  return WallStripPosition(x: col == 0 ? 10 : 166, y: row * 245.0 + (col == 1 ? 18 : 8), z: index + 1);
}

/// Tường ảnh cá nhân / của bạn bè (chuyển từ WallView.tsx)
class WallView extends StatefulWidget {
  final UserProfile currentUser;
  final List<UserProfile> friends;
  final String selectedWallUserId;
  final List<PhotoStrip> strips;
  final ValueChanged<String> onSelectWallUser;
  final ValueChanged<WallThemeId> onChangeMyWallTheme;
  final void Function(String stripId, WallStripPosition pos) onMoveStripPosition;
  final VoidCallback onResetMyWallPositions;
  final void Function(String stripId, String userId, double x, double y) onMoveStripTag;
  final ValueChanged<PhotoStrip> onInspectStrip;
  final ValueChanged<String> onShootForFriend;
  final VoidCallback onOpenVip;
  final VoidCallback onGoShoot;

  const WallView({
    super.key,
    required this.currentUser,
    required this.friends,
    required this.selectedWallUserId,
    required this.strips,
    required this.onSelectWallUser,
    required this.onChangeMyWallTheme,
    required this.onMoveStripPosition,
    required this.onResetMyWallPositions,
    required this.onMoveStripTag,
    required this.onInspectStrip,
    required this.onShootForFriend,
    required this.onOpenVip,
    required this.onGoShoot,
  });

  @override
  State<WallView> createState() => _WallViewState();
}

class _DragState {
  final String stripId;
  final double originX;
  final double originY;
  final int nextZ;
  Offset delta = Offset.zero;
  _DragState(this.stripId, this.originX, this.originY, this.nextZ);
}

class _WallViewState extends State<WallView> {
  _WallFilter _wallFilter = _WallFilter.all;
  bool _showThemePicker = false;
  bool _freeMoveMode = true;
  _DragState? _drag;

  UserProfile get _activeProfile {
    final all = [widget.currentUser, ...widget.friends];
    return all.where((u) => u.id == widget.selectedWallUserId).firstOrNull ?? widget.currentUser;
  }

  List<PhotoStrip> _wallStrips(UserProfile profile, bool isMyWall) {
    final me = widget.currentUser.id;
    final visible = widget.strips.where((s) {
      final owned = s.ownerId == profile.id;
      final tagged = s.taggedFriends.any((t) => t.userId == profile.id);
      if (!owned && !tagged) return false;
      // Kiểm tra quyền xem khi đang xem tường bạn bè
      if (!isMyWall && s.visibility == StripVisibility.selected) {
        final canView =
            s.ownerId == me || (s.recipientIds?.contains(me) ?? false) || s.taggedFriends.any((t) => t.userId == me);
        if (!canView) return false;
      }
      return true;
    }).toList();

    switch (_wallFilter) {
      case _WallFilter.video:
        return visible.where((s) => s.isVideoClip || s.btsFrames.length > 1).toList();
      case _WallFilter.tagged:
        return visible.where((s) => s.taggedFriends.isNotEmpty).toList();
      case _WallFilter.all:
        return visible;
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = _activeProfile;
    final isMyWall = profile.id == widget.currentUser.id;
    final theme = getWallTheme(profile.wallTheme);
    final strips = _wallStrips(profile, isMyWall);

    return WallSurface(
      theme: profile.wallTheme,
      child: Column(children: [
        _buildHeader(profile, isMyWall, theme, strips.length),
        Expanded(
          child: SingleChildScrollView(
            physics: _drag != null ? const NeverScrollableScrollPhysics() : const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 20),
            child: strips.isEmpty
                ? _buildEmpty()
                : (isMyWall && _freeMoveMode)
                    ? _buildFreeBoard(strips, profile)
                    : _buildGrid(strips, profile, isMyWall),
          ),
        ),
      ]),
    );
  }

  Widget _buildHeader(UserProfile profile, bool isMyWall, WallThemePreset theme, int count) {
    final retro = context.retro;
    final me = widget.currentUser;
    final dark = theme.isDark;
    final fg = dark ? Colors.white : Neo.ink;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1D1D20) : Neo.card,
        border: const Border(bottom: BorderSide(color: Neo.ink, width: 2)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          if (!isMyWall) ...[
            NeoIconButton(
              icon: LucideIcons.arrowLeft,
              color: retro.accent,
              tooltip: 'Quay lại tường của tôi',
              onTap: () {
                widget.onSelectWallUser(me.id);
                setState(() => _showThemePicker = false);
              },
            ),
            const SizedBox(width: 8),
          ],
          NeoAvatar(
            src: profile.avatar,
            size: 34,
            borderWidth: 1.8,
            shadow: 1.5,
            badge: profile.isVip ? const VipBadge(icon: LucideIcons.crown) : null,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Text(
                    isMyWall ? 'Tường của tôi' : 'Tường của ${profile.name}',
                    overflow: TextOverflow.ellipsis,
                    style: Neo.display(size: 13, color: fg, letterSpacing: -0.2),
                  ),
                ),
                const SizedBox(width: 6),
                NeoPill(color: retro.tag, child: Text('$count ảnh', style: Neo.mono(size: 8.5))),
              ]),
              Text(
                isMyWall && _freeMoveMode ? 'Kéo khung ảnh & avatar nhỏ tự do' : '@${profile.username} · ${profile.bio}',
                overflow: TextOverflow.ellipsis,
                style: Neo.sans(size: 10, weight: FontWeight.w500, color: dark ? Neo.zinc300 : Neo.zinc600),
              ),
            ]),
          ),
          const SizedBox(width: 8),
          if (isMyWall) ...[
            NeoButton(
              onTap: () => setState(() => _freeMoveMode = !_freeMoveMode),
              color: _freeMoveMode ? retro.accent : Colors.white,
              radius: 10,
              tooltip: 'Chuyển chế độ kéo tự do / xếp lưới',
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: IconText(
                icon: _freeMoveMode ? LucideIcons.move : LucideIcons.grid2x2,
                iconSize: 12,
                text: _freeMoveMode ? 'Tự do' : 'Lưới',
                style: Neo.sans(size: 10, weight: FontWeight.w800),
              ),
            ),
            if (_freeMoveMode && count > 0) ...[
              const SizedBox(width: 6),
              NeoIconButton(
                icon: LucideIcons.rotateCcw,
                size: 26,
                iconSize: 12,
                tooltip: 'Xếp gọn lại tường',
                onTap: widget.onResetMyWallPositions,
              ),
            ],
            const SizedBox(width: 6),
            NeoIconButton(
              icon: LucideIcons.palette,
              size: 26,
              iconSize: 12,
              color: _showThemePicker ? retro.tag : retro.accent2,
              tooltip: 'Đổi nền tường',
              onTap: () => setState(() => _showThemePicker = !_showThemePicker),
            ),
          ] else
            NeoButton(
              onTap: () => widget.onShootForFriend(profile.id),
              color: retro.accent,
              radius: 10,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: IconText(icon: LucideIcons.camera, iconSize: 12, text: 'Chụp gửi', style: Neo.sans(size: 10, weight: FontWeight.w800)),
            ),
        ]),

        // Bộ chọn nền tường (chỉ tường của mình)
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          child: isMyWall && _showThemePicker
              ? Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.only(top: 8),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: Neo.ink.withValues(alpha: 0.25), width: 1.5)),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    child: Row(children: [
                      for (final wt in wallThemes) ...[
                        _SwatchChip(
                          label: wt.label,
                          swatch: wt.swatch,
                          isVip: wt.isVip,
                          active: me.wallTheme == wt.id,
                          activeColor: retro.accent,
                          onTap: () {
                            if (wt.isVip && !me.isVip) {
                              widget.onOpenVip();
                              return;
                            }
                            widget.onChangeMyWallTheme(wt.id);
                          },
                        ),
                        const SizedBox(width: 6),
                      ],
                    ]),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),

        // Thanh lọc 3 mục
        const SizedBox(height: 8),
        Row(children: [
          for (final (id, label) in const [
            (_WallFilter.all, 'Tất cả'),
            (_WallFilter.video, 'Video'),
            (_WallFilter.tagged, 'Gắn thẻ'),
          ]) ...[
            GestureDetector(
              onTap: () => setState(() => _wallFilter = id),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                decoration: BoxDecoration(
                  color: _wallFilter == id ? retro.accent : Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Neo.ink, width: 1.5),
                  boxShadow: _wallFilter == id ? Neo.shadow(1.5) : null,
                ),
                child: Text(label, style: Neo.sans(size: 10, weight: FontWeight.w800)),
              ),
            ),
            const SizedBox(width: 6),
          ],
        ]),
      ]),
    );
  }

  Widget _buildEmpty() {
    final retro = context.retro;
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: NeoBox(
        radius: 18,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(children: [
          NeoBox(
            width: 44,
            height: 44,
            color: retro.accent2,
            radius: 16,
            borderWidth: 1.6,
            shadow: 2,
            child: const Icon(LucideIcons.users, size: 20, color: Neo.ink),
          ),
          const SizedBox(height: 10),
          Text('Chưa có tấm ảnh nào ở mục này', textAlign: TextAlign.center, style: Neo.display(size: 14)),
          const SizedBox(height: 4),
          Text(
            'Vào buồng chụp bấm ngay một dải 4-cut để treo lên tường nhé!',
            textAlign: TextAlign.center,
            style: Neo.sans(size: 12, color: Neo.zinc600),
          ),
          const SizedBox(height: 16),
          NeoButton.big(
            onTap: widget.onGoShoot,
            color: retro.accent,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: IconText(icon: LucideIcons.camera, text: 'Mở buồng chụp ngay', style: Neo.sans(size: 12, weight: FontWeight.w800)),
          ),
        ]),
      ),
    );
  }

  Widget _taggedLabel(String text) {
    return NeoPill(
      color: context.retro.tag,
      borderWidth: 1.4,
      shadow: 1.5,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: IconText(icon: LucideIcons.tag, iconSize: 10, text: text, style: Neo.sans(size: 9, weight: FontWeight.w800)),
    );
  }

  /// Bảng ghim tự do trên tường của mình
  Widget _buildFreeBoard(List<PhotoStrip> strips, UserProfile profile) {
    final maxZ = strips.asMap().entries.fold<int>(1, (acc, e) => math.max(acc, e.value.wallPos?.z ?? e.key + 1));
    var maxBottom = 380.0;
    for (var i = 0; i < strips.length; i++) {
      final s = strips[i];
      final pos = s.wallPos ?? _defaultWallPosition(i);
      final est = s.orientation == StripOrientation.landscape
          ? (s.layout == StripLayoutId.l2x2 || s.layout == StripLayoutId.l2x3 ? 220.0 : 175.0)
          : s.layout == StripLayoutId.l1x4
              ? 440.0
              : s.layout == StripLayoutId.l2x3
                  ? 320.0
                  : 270.0;
      maxBottom = math.max(maxBottom, pos.y + est);
    }
    final canvasHeight = maxBottom + 36;

    // Sắp xếp theo z để dải trên cùng được vẽ sau
    final ordered = strips.asMap().entries.toList()
      ..sort((a, b) {
        int z(MapEntry<int, PhotoStrip> e) =>
            _drag?.stripId == e.value.id ? maxZ + 20 : (e.value.wallPos ?? _defaultWallPosition(e.key)).z;
        return z(a).compareTo(z(b));
      });

    return LayoutBuilder(builder: (context, c) {
      final boardWidth = c.maxWidth;
      return SizedBox(
        height: canvasHeight,
        width: boardWidth,
        child: Stack(clipBehavior: Clip.none, children: [
          for (final entry in ordered)
            () {
              final idx = entry.key;
              final strip = entry.value;
              final pos = strip.wallPos ?? _defaultWallPosition(idx);
              final dragging = _drag?.stripId == strip.id;
              final cardW = _cardWidth(strip);
              return Positioned(
                key: ValueKey(strip.id),
                left: pos.x,
                top: pos.y + 4,
                width: cardW,
                child: GestureDetector(
                  onPanStart: (_) => setState(() => _drag = _DragState(strip.id, pos.x, pos.y, maxZ + 1)),
                  onPanUpdate: (d) {
                    final drag = _drag;
                    if (drag == null || drag.stripId != strip.id) return;
                    drag.delta += d.delta;
                    final maxX = math.max(8.0, boardWidth - cardW);
                    widget.onMoveStripPosition(
                      strip.id,
                      WallStripPosition(
                        x: (drag.originX + drag.delta.dx).clamp(0.0, maxX).roundToDouble(),
                        y: math.max(4.0, drag.originY + drag.delta.dy).roundToDouble(),
                        z: drag.nextZ,
                      ),
                    );
                  },
                  onPanEnd: (_) => setState(() => _drag = null),
                  onPanCancel: () => setState(() => _drag = null),
                  child: MouseRegion(
                    cursor: dragging ? SystemMouseCursors.grabbing : SystemMouseCursors.grab,
                    child: AnimatedRotation(
                      turns: (dragging ? 0 : strip.tiltDeg) / 360,
                      duration: const Duration(milliseconds: 150),
                      child: AnimatedScale(
                        scale: dragging ? 1.035 : 1,
                        duration: const Duration(milliseconds: 150),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            boxShadow: dragging
                                ? const [BoxShadow(color: Color(0x40000000), blurRadius: 24, offset: Offset(0, 12))]
                                : null,
                          ),
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            PhotoStripCard(
                              strip: strip,
                              size: StripSize.wall,
                              disableTilt: true,
                              editableTags: true,
                              onMoveTag: (uid, x, y) => widget.onMoveStripTag(strip.id, uid, x, y),
                              onClick: () => widget.onInspectStrip(strip),
                            ),
                            if (strip.ownerId != profile.id)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: IgnorePointer(child: _taggedLabel('${strip.ownerName} gắn thẻ bạn')),
                              ),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }(),
        ]),
      );
    });
  }

  /// Lưới 2 cột (tường bạn bè hoặc chế độ Lưới)
  Widget _buildGrid(List<PhotoStrip> strips, UserProfile profile, bool isMyWall) {
    Widget item(PhotoStrip strip) => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: _cardWidth(strip)),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                PhotoStripCard(
                  strip: strip,
                  size: StripSize.wall,
                  editableTags: isMyWall,
                  onMoveTag: isMyWall ? (uid, x, y) => widget.onMoveStripTag(strip.id, uid, x, y) : null,
                  onClickTaggedFriend: !isMyWall ? widget.onSelectWallUser : null,
                  onClick: () => widget.onInspectStrip(strip),
                ),
                if (strip.ownerId != profile.id)
                  Padding(padding: const EdgeInsets.only(top: 6), child: _taggedLabel('Thẻ từ ${strip.ownerName}')),
              ]),
            ),
          ),
        );

    final left = [for (var i = 0; i < strips.length; i += 2) strips[i]];
    final right = [for (var i = 1; i < strips.length; i += 2) strips[i]];
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Column(children: left.map(item).toList())),
        const SizedBox(width: 12),
        Expanded(child: Padding(padding: const EdgeInsets.only(top: 12), child: Column(children: right.map(item).toList()))),
      ]),
    );
  }
}

class _SwatchChip extends StatelessWidget {
  final String label;
  final Color swatch;
  final bool isVip;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  const _SwatchChip({
    required this.label,
    required this.swatch,
    required this.isVip,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: active ? activeColor : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Neo.ink, width: 1.5),
          boxShadow: active ? Neo.shadow(1.5) : null,
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: swatch, shape: BoxShape.circle, border: Border.all(color: Neo.ink, width: 1)),
          ),
          const SizedBox(width: 4),
          Text(label, style: Neo.sans(size: 10, weight: FontWeight.w800)),
          if (isVip) ...[const SizedBox(width: 4), const Icon(LucideIcons.crown, size: 10, color: Neo.ink)],
        ]),
      ),
    );
  }
}
