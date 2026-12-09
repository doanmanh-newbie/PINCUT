import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/booth_presets.dart';
import '../models/booth.dart';
import '../theme/neo.dart';
import 'photo_image.dart';
import 'wall_background.dart';

/// Phụ kiện treo dải ảnh (băng dính, kẹp, đinh ghim...)
class PinHardware extends StatelessWidget {
  final PinHardwareId pin;
  final bool compact;
  const PinHardware({super.key, required this.pin, this.compact = false});

  static double topOffset(PinHardwareId pin) => switch (pin) {
        PinHardwareId.binderClip => -14,
        PinHardwareId.pushPin => -8,
        _ => -10,
      };

  @override
  Widget build(BuildContext context) {
    final scale = compact ? 0.9 : 1.0;
    Widget w;
    double angle = 0;
    switch (pin) {
      case PinHardwareId.washiCream:
      case PinHardwareId.washiCoral:
        angle = pin == PinHardwareId.washiCream ? -2 : 2;
        w = Container(
          width: 52,
          height: 18,
          decoration: BoxDecoration(
            color: pin == PinHardwareId.washiCream ? const Color(0xFFF5E6C8) : Neo.coral,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: Neo.ink, width: 1.4),
            boxShadow: Neo.shadow(1.5),
          ),
        );
      case PinHardwareId.binderClip:
        w = Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 16,
            height: 12,
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: Neo.ink, width: 2),
                left: BorderSide(color: Neo.ink, width: 2),
                right: BorderSide(color: Neo.ink, width: 2),
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -4),
            child: Container(
              width: 28,
              height: 12,
              decoration: BoxDecoration(
                color: Neo.ink,
                borderRadius: BorderRadius.circular(3),
                boxShadow: const [BoxShadow(color: Color(0x591A1A1A), offset: Offset(1.5, 1.5))],
              ),
            ),
          ),
        ]);
      case PinHardwareId.pushPin:
        w = Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFFFF5447),
            border: Border.all(color: Neo.ink, width: 1.6),
            boxShadow: Neo.shadow(1.5),
          ),
          alignment: Alignment.center,
          child: Container(width: 6, height: 6, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xCCFFFFFF))),
        );
      case PinHardwareId.vipPearl:
        w = Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.white, Color(0xFFFFF2C9), Color(0xFFF3B63A)],
            ),
            border: Border.all(color: Neo.ink, width: 1.6),
            boxShadow: Neo.shadow(1.5),
          ),
        );
      case PinHardwareId.vipFilmTape:
        angle = -1;
        w = Container(
          width: 64,
          height: 20,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: Neo.ink,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: Neo.ink, width: 1.4),
            boxShadow: const [BoxShadow(color: Color(0x591A1A1A), offset: Offset(1.5, 1.5))],
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Container(width: 6, height: 6, color: const Color(0xFFFFE135)),
            Text('35MM', style: Neo.mono(size: 7, color: const Color(0xFFFFE135), letterSpacing: 1.4)),
            Container(width: 6, height: 6, color: const Color(0xFFFFE135)),
          ]),
        );
    }
    return IgnorePointer(
      child: Transform.rotate(angle: angle * math.pi / 180, child: Transform.scale(scale: scale, child: w)),
    );
  }
}

/// Dải ảnh photobooth (chuyển từ PhotoStripCard.tsx)
class PhotoStripCard extends StatefulWidget {
  final PhotoStrip strip;
  final StripSize size;
  final bool playBts;
  final bool forceStatic;
  final bool showPin;
  final bool showOwnerBadge;
  final bool disableTilt;
  final bool editableTags;
  final void Function(String userId, double x, double y)? onMoveTag;
  final void Function(String userId)? onClickTaggedFriend;
  final VoidCallback? onClick;

  const PhotoStripCard({
    super.key,
    required this.strip,
    this.size = StripSize.wall,
    this.playBts = false,
    this.forceStatic = false,
    this.showPin = true,
    this.showOwnerBadge = false,
    this.disableTilt = false,
    this.editableTags = false,
    this.onMoveTag,
    this.onClickTaggedFriend,
    this.onClick,
  });

  @override
  State<PhotoStripCard> createState() => _PhotoStripCardState();
}

class _PhotoStripCardState extends State<PhotoStripCard> {
  int _btsIndex = 0;
  Timer? _timer;
  String? _draggingTagId;
  bool _pressed = false;
  final _tagLayerKey = GlobalKey();

  PhotoStrip get strip => widget.strip;
  bool get _shouldPlayLive => !widget.forceStatic && (widget.playBts || strip.isVideoClip);
  List<String> get _frames => strip.btsFrames.isNotEmpty ? strip.btsFrames : strip.photos;

  @override
  void initState() {
    super.initState();
    _syncTimer();
  }

  @override
  void didUpdateWidget(PhotoStripCard old) {
    super.didUpdateWidget(old);
    if (old.playBts != widget.playBts || old.forceStatic != widget.forceStatic || old.strip.id != widget.strip.id) {
      _syncTimer();
    }
  }

  void _syncTimer() {
    _timer?.cancel();
    _timer = null;
    if (!_shouldPlayLive || _frames.length <= 1) return;
    _timer = Timer.periodic(Duration(milliseconds: widget.playBts ? 440 : 720), (_) {
      if (mounted) setState(() => _btsIndex = (_btsIndex + 1) % _frames.length);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _handleTagDrag(String userId, Offset globalPos) {
    final box = _tagLayerKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || box.size.isEmpty) return;
    final local = box.globalToLocal(globalPos);
    final pctX = (local.dx / box.size.width * 100).clamp(10.0, 90.0);
    final pctY = (local.dy / box.size.height * 100).clamp(10.0, 90.0);
    widget.onMoveTag?.call(userId, (pctX * 10).round() / 10, (pctY * 10).round() / 10);
  }

  @override
  Widget build(BuildContext context) {
    final retro = context.retro;
    final size = widget.size;
    final isLandscape = strip.orientation == StripOrientation.landscape;
    final layout = getEffectiveLayout(strip.layout, strip.orientation);
    final frame = getFramePreset(strip.frame);
    final filter = getFilterPreset(strip.filter);
    final isRibbon = size == StripSize.ribbon;
    final isWall = size == StripSize.wall;
    final isChecker = strip.frame == FrameStyleId.dinerChecker;
    final isSlenderRibbon = isRibbon && !isLandscape && strip.layout == StripLayoutId.l1x4 && !_shouldPlayLive;

    final pad = isRibbon
        ? (isSlenderRibbon ? const EdgeInsets.fromLTRB(2.5, 2.5, 2.5, 4) : const EdgeInsets.fromLTRB(4, 4, 4, 6))
        : isWall
            ? const EdgeInsets.fromLTRB(6, 6, 6, 8)
            : size == StripSize.preview
                ? const EdgeInsets.fromLTRB(8, 8, 8, 14)
                : const EdgeInsets.fromLTRB(12, 12, 12, 18);
    final gap = isRibbon ? 2.0 : (isWall ? 4.0 : 6.0);
    final cellAspect = isLandscape ? 4 / 3 : 3 / 4;

    final textColor = isChecker ? Neo.zinc900 : frame.text;
    final subColor = isChecker ? Neo.zinc500 : frame.subText;

    TextStyle captionStyle() {
      switch (strip.captionFont) {
        case CaptionFontId.hand:
          return Neo.hand(size: isRibbon ? 9.5 : (isWall ? 12 : 14), color: textColor, height: 1.25);
        case CaptionFontId.mono:
          return Neo.mono(size: isRibbon ? 7.5 : (isWall ? 9 : 10), weight: FontWeight.w400, color: textColor, letterSpacing: -0.3);
        case CaptionFontId.sans:
          return Neo.sans(size: isRibbon ? 8 : (isWall ? 10 : 11), weight: FontWeight.w600, color: textColor);
      }
    }

    // ---- Lưới ảnh hoặc video live ----
    Widget media;
    if (_shouldPlayLive) {
      final frames = _frames;
      final idx = _btsIndex % frames.length;
      media = ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: Container(
          color: Neo.zinc900,
          child: Stack(
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 380),
                switchInCurve: Curves.easeOut,
                layoutBuilder: (current, previous) => Stack(children: [...previous, ?current]),
                child: AspectRatio(
                  key: ValueKey('${strip.id}-v-$idx'),
                  aspectRatio: cellAspect,
                  child: PhotoImage(frames[idx], fit: BoxFit.cover, filter: filter.colorFilter),
                ),
              ),
              const Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Color(0x40000000), Colors.transparent, Color(0x1A000000)],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 6,
                top: 6,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: isRibbon ? 6 : 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: retro.accent,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: Neo.ink, width: 1),
                    boxShadow: Neo.shadow(1.5),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const _PulseDot(size: 6),
                    const SizedBox(width: 4),
                    Text(widget.playBts ? 'BTS LIVE' : 'VIDEO', style: Neo.mono(size: isRibbon ? 7 : 9)),
                  ]),
                ),
              ),
              if (frames.length > 1)
                Positioned(
                  left: 6,
                  right: 6,
                  bottom: 6,
                  child: Row(children: [
                    for (var i = 0; i < frames.length; i++) ...[
                      if (i > 0) const SizedBox(width: 2),
                      Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          height: 2.5,
                          decoration: BoxDecoration(
                            color: i == idx ? Colors.white : Colors.white.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                    ],
                  ]),
                ),
            ],
          ),
        ),
      );
    } else {
      final photos = strip.photos.take(layout.shotCount).toList();
      final rows = <Widget>[];
      for (var r = 0; r * layout.cols < photos.length; r++) {
        final cells = <Widget>[];
        for (var c = 0; c < layout.cols; c++) {
          final i = r * layout.cols + c;
          if (c > 0) cells.add(SizedBox(width: gap));
          cells.add(Expanded(
            child: i < photos.length
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(isRibbon ? 2 : 3),
                    child: Stack(children: [
                      AspectRatio(
                        aspectRatio: cellAspect,
                        child: PhotoImage(photos[i], fit: BoxFit.cover, filter: filter.colorFilter),
                      ),
                      if (!isRibbon)
                        const Positioned.fill(
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.bottomLeft,
                                  end: Alignment.topRight,
                                  colors: [Color(0x0D000000), Colors.transparent, Color(0x1AFFFFFF)],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ]),
                  )
                : const SizedBox(),
          ));
        }
        if (r > 0) rows.add(SizedBox(height: gap));
        rows.add(Row(crossAxisAlignment: CrossAxisAlignment.start, children: cells));
      }
      media = Column(mainAxisSize: MainAxisSize.min, children: rows);
    }

    // ---- Chân dải ảnh: chú thích + tem ngày ----
    final footer = Padding(
      padding: EdgeInsets.only(top: isRibbon ? 4 : (isWall ? 6 : 10), bottom: isChecker ? 2 : 0),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (strip.caption.isNotEmpty && !isRibbon)
          Text(strip.caption,
              textAlign: TextAlign.center, maxLines: isWall ? 1 : 2, overflow: TextOverflow.ellipsis, style: captionStyle()),
        if (isRibbon)
          Text(layout.shortLabel.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Neo.mono(size: 7, weight: FontWeight.w700, color: subColor, letterSpacing: 0.7)),
        if (strip.showDateStamp && !isRibbon)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              '${strip.dateStamp} · ${strip.locationStamp}'.toUpperCase(),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Neo.mono(size: isWall ? 7.5 : 8.5, color: subColor, letterSpacing: isWall ? 0.75 : 1.2),
            ),
          ),
      ]),
    );

    Widget inner = Padding(
      padding: frame.hasSprockets && !isRibbon
          ? (isLandscape ? const EdgeInsets.symmetric(vertical: 10) : const EdgeInsets.symmetric(horizontal: 12))
          : EdgeInsets.zero,
      child: Column(mainAxisSize: MainAxisSize.min, children: [media, footer]),
    );

    if (frame.hasSprockets && !isRibbon) {
      inner = Stack(children: [
        inner,
        Positioned.fill(child: IgnorePointer(child: _Sprockets(landscape: isLandscape))),
      ]);
    }

    inner = ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Container(
        color: isChecker ? Colors.white : null,
        padding: isChecker ? EdgeInsets.all(isRibbon ? 4 : 6) : null,
        child: inner,
      ),
    );

    // ---- Khung ngoài ----
    final radius = BorderRadius.circular(10);
    Widget frameBody = Container(
      padding: pad,
      decoration: BoxDecoration(
        color: frame.bg,
        borderRadius: radius,
        border: Border.all(color: Neo.ink, width: isRibbon ? 1.4 : 1.8),
        boxShadow: Neo.shadow(isRibbon ? 2 : 3.5),
      ),
      child: inner,
    );

    if (isChecker || strip.frame == FrameStyleId.vipHolo) {
      frameBody = Container(
        decoration: BoxDecoration(borderRadius: radius, boxShadow: Neo.shadow(isRibbon ? 2 : 3.5)),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(children: [
            Positioned.fill(
              child: isChecker ? const CustomPaint(painter: CheckerPainter()) : _HoloBackground(gradient: frame.bgGradient!),
            ),
            Container(
              padding: pad,
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(color: Neo.ink, width: isRibbon ? 1.4 : 1.8),
              ),
              child: inner,
            ),
          ]),
        ),
      );
    }

    // ---- Avatar bạn bè được gắn thẻ ----
    final tags = strip.taggedFriends;
    final tagLayer = Positioned.fill(
      child: LayoutBuilder(
        key: _tagLayerKey,
        builder: (context, c) {
          final avatarSize = isRibbon
              ? (isSlenderRibbon ? 14.0 : 16.0)
              : isWall
                  ? (tags.length >= 4 ? 20.0 : 22.0)
                  : 28.0;
          return Stack(clipBehavior: Clip.none, children: [
            for (final tag in tags)
              _TagAvatar(
                key: ValueKey(tag.userId),
                tag: tag,
                left: c.maxWidth * tag.x / 100,
                top: c.maxHeight * tag.y / 100,
                size: avatarSize,
                showName: !isRibbon,
                editable: widget.editableTags && widget.onMoveTag != null,
                dragging: _draggingTagId == tag.userId,
                onDragStart: () => setState(() => _draggingTagId = tag.userId),
                onDragUpdate: (g) => _handleTagDrag(tag.userId, g),
                onDragEnd: () => setState(() => _draggingTagId = null),
                onTap: (!widget.editableTags && widget.onClickTaggedFriend != null)
                    ? () => widget.onClickTaggedFriend!(tag.userId)
                    : null,
                tagColor: retro.tag,
              ),
          ]);
        },
      ),
    );

    // ---- Huy hiệu nhỏ trên tường ----
    final badges = <Widget>[
      if (!strip.isVideoClip && strip.btsFrames.length > 1) _MicroBadge(color: retro.accent, icon: LucideIcons.play, label: 'BTS', filledIcon: true),
      if (strip.visibility == StripVisibility.selected) _MicroBadge(color: retro.accent2, icon: LucideIcons.lock, label: 'RIÊNG'),
      if (strip.isCollab) const _MicroBadge(color: Neo.coral, icon: LucideIcons.users, label: '2+2'),
      if (strip.isVipExport) _MicroBadge(color: retro.tag, icon: LucideIcons.sparkles, label: 'VIP'),
    ];

    Widget card = Stack(clipBehavior: Clip.none, children: [
      frameBody,
      if (tags.isNotEmpty) tagLayer,
      if (isWall && badges.isNotEmpty)
        Positioned(
          right: 8,
          top: 8,
          child: IgnorePointer(
            child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (var i = 0; i < badges.length; i++) ...[if (i > 0) const SizedBox(height: 4), badges[i]],
            ]),
          ),
        ),
      if (widget.showPin)
        Positioned(
          top: PinHardware.topOffset(strip.pin),
          left: 0,
          right: 0,
          child: Center(child: PinHardware(pin: strip.pin, compact: isWall || isRibbon)),
        ),
    ]);

    if (widget.showOwnerBadge) {
      card = Column(mainAxisSize: MainAxisSize.min, children: [
        card,
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
          child: Row(children: [
            ClipOval(child: PhotoImage(strip.ownerAvatar, width: 18, height: 18)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(strip.ownerName,
                  overflow: TextOverflow.ellipsis, style: Neo.sans(size: 11, weight: FontWeight.w600, color: Neo.zinc700)),
            ),
            Icon(LucideIcons.film, size: 10, color: Neo.zinc400),
            const SizedBox(width: 2),
            Text(layout.shortLabel, style: Neo.mono(size: 9, weight: FontWeight.w400, color: Neo.zinc400)),
          ]),
        ),
      ]);
    }

    if (widget.onClick != null) {
      card = MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          onTap: widget.onClick,
          child: AnimatedScale(
            scale: _pressed ? 0.985 : 1,
            duration: const Duration(milliseconds: 150),
            child: card,
          ),
        ),
      );
    }

    if (isWall && !widget.disableTilt) {
      card = Transform.rotate(angle: strip.tiltDeg * math.pi / 180, child: card);
    }
    return card;
  }
}

class _TagAvatar extends StatelessWidget {
  final TaggedFriendPin tag;
  final double left;
  final double top;
  final double size;
  final bool showName;
  final bool editable;
  final bool dragging;
  final VoidCallback onDragStart;
  final ValueChanged<Offset> onDragUpdate;
  final VoidCallback onDragEnd;
  final VoidCallback? onTap;
  final Color tagColor;

  const _TagAvatar({
    super.key,
    required this.tag,
    required this.left,
    required this.top,
    required this.size,
    required this.showName,
    required this.editable,
    required this.dragging,
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
    required this.onTap,
    required this.tagColor,
  });

  @override
  Widget build(BuildContext context) {
    final firstName = tag.name.split(' ').last;
    Widget content = AnimatedScale(
      scale: dragging ? 1.18 : 1,
      duration: const Duration(milliseconds: 120),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            border: Border.all(color: Neo.ink, width: 1.6),
            boxShadow: [
              const BoxShadow(color: Neo.ink, offset: Offset(1.5, 1.5)),
              if (dragging) const BoxShadow(color: Neo.ink, spreadRadius: 3),
            ],
          ),
          child: ClipOval(child: PhotoImage(tag.avatar)),
        ),
        if (showName && (editable || dragging))
          Container(
            margin: const EdgeInsets.only(top: 2),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0.5),
            decoration: BoxDecoration(
              color: tagColor,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: Neo.ink, width: 1),
              boxShadow: Neo.shadow(1),
            ),
            child: Text(firstName, style: Neo.sans(size: 8, weight: FontWeight.w800)),
          ),
      ]),
    );

    content = Tooltip(
      message: editable ? 'Kéo để di chuyển avatar của ${tag.name}' : 'Gắn thẻ: ${tag.name} (@${tag.username})',
      child: content,
    );

    return Positioned(
      left: left,
      top: top,
      child: FractionalTranslation(
        translation: Offset(-0.5, showName && editable ? -0.35 : -0.5),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          onPanStart: editable ? (_) => onDragStart() : null,
          onPanUpdate: editable ? (d) => onDragUpdate(d.globalPosition) : null,
          onPanEnd: editable ? (_) => onDragEnd() : null,
          onPanCancel: editable ? onDragEnd : null,
          child: MouseRegion(
            cursor: editable ? (dragging ? SystemMouseCursors.grabbing : SystemMouseCursors.grab) : (onTap != null ? SystemMouseCursors.click : MouseCursor.defer),
            child: content,
          ),
        ),
      ),
    );
  }
}

class _MicroBadge extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String label;
  final bool filledIcon;
  const _MicroBadge({required this.color, required this.icon, required this.label, this.filledIcon = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Neo.ink, width: 1.3),
        boxShadow: Neo.shadow(1.5),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 8, color: Neo.ink, fill: filledIcon ? 1 : null),
        const SizedBox(width: 2),
        Text(label, style: Neo.mono(size: 7.5)),
      ]),
    );
  }
}

class _Sprockets extends StatelessWidget {
  final bool landscape;
  const _Sprockets({required this.landscape});

  @override
  Widget build(BuildContext context) {
    const c = Color(0xE6FAF3E6);
    Widget hole(double w, double h) =>
        Container(width: w, height: h, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(1)));
    if (landscape) {
      Widget row() => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: List.generate(9, (_) => hole(8, 6))),
          );
      return Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Padding(padding: const EdgeInsets.only(top: 2), child: row()),
        Padding(padding: const EdgeInsets.only(bottom: 2), child: row()),
      ]);
    }
    Widget col() => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: List.generate(7, (_) => hole(6, 8))),
        );
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Padding(padding: const EdgeInsets.only(left: 2), child: col()),
      Padding(padding: const EdgeInsets.only(right: 2), child: col()),
    ]);
  }
}

/// Nền hologram ánh kim chuyển sắc (frame-holo)
class _HoloBackground extends StatefulWidget {
  final Gradient gradient;
  const _HoloBackground({required this.gradient});

  @override
  State<_HoloBackground> createState() => _HoloBackgroundState();
}

class _HoloBackgroundState extends State<_HoloBackground> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.gradient as LinearGradient;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_c.value);
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-2.2 + 2.2 * t, -1),
              end: Alignment(0 + 2.2 * t, 1),
              colors: g.colors,
              stops: g.stops,
            ),
          ),
        );
      },
    );
  }
}

/// Chấm tròn nhấp nháy (animate-pulse)
class _PulseDot extends StatefulWidget {
  final double size;
  const _PulseDot({required this.size});

  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween(begin: 1.0, end: 0.4).animate(_c),
        child: Container(width: widget.size, height: widget.size, decoration: const BoxDecoration(color: Neo.ink, shape: BoxShape.circle)),
      );
}

/// Chấm nhấp nháy dùng chung bên ngoài
class PulseDot extends StatelessWidget {
  final double size;
  final Color color;
  const PulseDot({super.key, this.size = 8, this.color = Neo.ink});

  @override
  Widget build(BuildContext context) => _ColoredPulse(size: size, color: color);
}

class _ColoredPulse extends StatefulWidget {
  final double size;
  final Color color;
  const _ColoredPulse({required this.size, required this.color});

  @override
  State<_ColoredPulse> createState() => _ColoredPulseState();
}

class _ColoredPulseState extends State<_ColoredPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween(begin: 1.0, end: 0.4).animate(_c),
        child: Container(width: widget.size, height: widget.size, decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle)),
      );
}
