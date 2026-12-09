import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/booth_presets.dart';
import '../models/booth.dart';
import '../theme/neo.dart';
import '../utils/strip_exporter.dart';
import '../widgets/neo_widgets.dart';
import '../widgets/photo_image.dart';
import '../widgets/photo_strip_card.dart';
import '../widgets/wall_background.dart';

enum _StudioTab { frame, text, pin, publish }

const _defaultTagSlots = [
  (84.0, 16.0),
  (16.0, 18.0),
  (84.0, 48.0),
  (16.0, 52.0),
  (82.0, 80.0),
  (18.0, 80.0),
  (50.0, 16.0),
  (50.0, 82.0),
];

/// Print Studio sau khi chụp (chuyển từ PrintStudioModal.tsx)
class PrintStudioModal extends StatefulWidget {
  final PhotoStrip draftStrip;
  final List<UserProfile> friends;
  final bool isVipUser;
  final String? defaultTargetFriendId;
  final VoidCallback onOpenVip;
  final VoidCallback onDiscard;
  final ValueChanged<PhotoStrip> onPublish;

  const PrintStudioModal({
    super.key,
    required this.draftStrip,
    required this.friends,
    required this.isVipUser,
    required this.defaultTargetFriendId,
    required this.onOpenVip,
    required this.onDiscard,
    required this.onPublish,
  });

  @override
  State<PrintStudioModal> createState() => _PrintStudioModalState();
}

class _PrintStudioModalState extends State<PrintStudioModal> {
  late FrameStyleId _frame = widget.draftStrip.frame;
  late PinHardwareId _pin = widget.draftStrip.pin;
  late StripOrientation _orientation = widget.draftStrip.orientation;
  late final _captionCtrl = TextEditingController(text: widget.draftStrip.caption);
  late CaptionFontId _captionFont = widget.draftStrip.captionFont;
  late final _locationCtrl = TextEditingController(text: widget.draftStrip.locationStamp);
  late bool _showDateStamp = widget.draftStrip.showDateStamp;
  bool _playBts = false;
  bool _forceStatic = false;
  late _StudioTab _activeTab = widget.defaultTargetFriendId != null ? _StudioTab.publish : _StudioTab.frame;

  late StripVisibility _visibility =
      widget.defaultTargetFriendId != null ? StripVisibility.selected : StripVisibility.all;
  late List<String> _selectedRecipientIds =
      widget.defaultTargetFriendId != null ? [widget.defaultTargetFriendId!] : [];
  late List<TaggedFriendPin> _taggedFriends = _initialTags();
  String? _toast;
  Timer? _toastTimer;
  final _previewKey = GlobalKey();

  List<TaggedFriendPin> _initialTags() {
    if (widget.isVipUser && widget.defaultTargetFriendId != null) {
      final f = widget.friends.where((f) => f.id == widget.defaultTargetFriendId).firstOrNull;
      if (f != null) {
        return [
          TaggedFriendPin(
            userId: f.id,
            name: f.name,
            username: f.username,
            avatar: f.avatar,
            x: _defaultTagSlots[0].$1,
            y: _defaultTagSlots[0].$2,
          ),
        ];
      }
    }
    return widget.draftStrip.taggedFriends;
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _captionCtrl.dispose();
    _locationCtrl.dispose();
    super.dispose();
  }

  PhotoStrip get _previewStrip {
    final loc = _locationCtrl.text.trim().toUpperCase();
    return widget.draftStrip.copyWith(
      orientation: _orientation,
      frame: _frame,
      pin: _pin,
      caption: _captionCtrl.text,
      captionFont: _captionFont,
      locationStamp: loc.isEmpty ? 'SAIGON' : loc,
      showDateStamp: _showDateStamp,
      visibility: _visibility,
      recipientIds: _visibility == StripVisibility.selected ? List.of(_selectedRecipientIds) : null,
      taggedFriends: widget.isVipUser ? _taggedFriends : const [],
      isVipExport: widget.isVipUser,
    );
  }

  void _showToast(String msg) {
    _toastTimer?.cancel();
    setState(() => _toast = msg);
    _toastTimer = Timer(const Duration(milliseconds: 2400), () {
      if (mounted) setState(() => _toast = null);
    });
  }

  Future<void> _handleDownloadPng() async {
    _showToast('Đang xuất dải ảnh PNG...');
    final ok = await exportStripAsPng(_previewKey, _previewStrip, widget.isVipUser);
    if (!mounted) return;
    _showToast(ok
        ? (widget.isVipUser ? 'Đã lưu bản 4K không watermark!' : 'Đã lưu ảnh PNG về máy!')
        : 'Không thể lưu ảnh trên thiết bị này.');
  }

  Future<void> _handleDownloadBts() async {
    _showToast('Đang tạo video hậu trường...');
    final ok = await exportBtsVideoClip(_previewStrip);
    if (!mounted) return;
    _showToast(ok ? 'Đã lưu video BTS (.gif) về máy!' : 'Không thể xuất video trên trình duyệt này.');
  }

  void _toggleRecipient(String id) {
    setState(() {
      _selectedRecipientIds =
          _selectedRecipientIds.contains(id) ? _selectedRecipientIds.where((x) => x != id).toList() : [..._selectedRecipientIds, id];
    });
  }

  void _toggleTaggedFriend(UserProfile f) {
    if (!widget.isVipUser) {
      widget.onOpenVip();
      return;
    }
    setState(() {
      if (_taggedFriends.any((t) => t.userId == f.id)) {
        _taggedFriends = _taggedFriends.where((t) => t.userId != f.id).toList();
      } else {
        final slot = _defaultTagSlots[_taggedFriends.length % _defaultTagSlots.length];
        _taggedFriends = [
          ..._taggedFriends,
          TaggedFriendPin(userId: f.id, name: f.name, username: f.username, avatar: f.avatar, x: slot.$1, y: slot.$2),
        ];
      }
    });
  }

  void _handlePublish() {
    if (_visibility == StripVisibility.selected && _selectedRecipientIds.isEmpty) {
      setState(() => _activeTab = _StudioTab.publish);
      _showToast('Hãy chọn ít nhất 1 người bạn để gửi riêng!');
      return;
    }
    widget.onPublish(_previewStrip);
  }

  @override
  Widget build(BuildContext context) {
    final retro = context.retro;
    final draft = widget.draftStrip;
    final isLandscape = _orientation == StripOrientation.landscape;
    final isLive = !_forceStatic && (_playBts || draft.isVideoClip);
    final previewWidth = getStripOuterWidth(draft.layout, _orientation, draft.isVideoClip, StripSize.preview);

    return Material(
      color: Neo.surface,
      child: Column(children: [
        // Thanh studio phía trên
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: const BoxDecoration(color: Neo.card, border: Border(bottom: BorderSide(color: Neo.ink, width: 2))),
          child: Row(children: [
            NeoButton(
              onTap: widget.onDiscard,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: IconText(icon: LucideIcons.x, text: 'Chụp lại', style: Neo.sans(size: 12, weight: FontWeight.w800)),
            ),
            Expanded(
              child: Column(children: [
                NeoPill(
                  color: retro.tag,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0.5),
                  child: Text('PRINT STUDIO', style: Neo.mono(size: 9, letterSpacing: 1.3)),
                ),
                const SizedBox(height: 2),
                Text('Trình bày dải ảnh', style: Neo.sans(size: 11, weight: FontWeight.w900)),
              ]),
            ),
            NeoIconButton(
              icon: isLandscape ? LucideIcons.rectangleHorizontal : LucideIcons.rectangleVertical,
              size: 30,
              color: isLandscape ? retro.accent : Colors.white,
              tooltip: isLandscape ? 'Đang ngang (chạm để xoay dọc)' : 'Đang dọc (chạm để xoay ngang)',
              onTap: () => setState(() => _orientation = isLandscape ? StripOrientation.portrait : StripOrientation.landscape),
            ),
            const SizedBox(width: 6),
            NeoButton(
              onTap: () => setState(() {
                if (draft.isVideoClip) {
                  _forceStatic = !_forceStatic;
                } else {
                  _playBts = !_playBts;
                }
              }),
              color: isLive ? retro.tag : retro.accent2,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(LucideIcons.play, size: 12, color: Neo.ink, fill: 1),
                const SizedBox(width: 4),
                Text(
                  draft.isVideoClip ? (_forceStatic ? 'Video' : 'Ảnh') : (_playBts ? 'Ảnh' : 'BTS'),
                  style: Neo.sans(size: 12, weight: FontWeight.w800),
                ),
              ]),
            ),
          ]),
        ),

        // Khe máy in + dải ảnh trượt ra
        Expanded(
          child: WallSurface(
            theme: WallThemeId.plaster,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Column(children: [
                Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: math.max(previewWidth + 28, 220),
                    child: Column(children: [
                      NeoBox(
                        radius: 12,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        child: Container(height: 8, decoration: BoxDecoration(color: Neo.ink, borderRadius: BorderRadius.circular(99))),
                      ),
                      Transform.translate(
                        offset: const Offset(0, -4),
                        child: ClipRect(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(8, 14, 8, 8),
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: 1),
                              duration: const Duration(milliseconds: 850),
                              curve: const Cubic(0.22, 1, 0.36, 1),
                              builder: (context, t, child) {
                                final slide = t < 0.65 ? -0.68 + (0.72 * t / 0.65) : 0.04 * (1 - (t - 0.65) / 0.35);
                                final scale = t < 0.65 ? 0.95 + 0.06 * t / 0.65 : 1.01 - 0.01 * (t - 0.65) / 0.35;
                                return FractionalTranslation(
                                  translation: Offset(0, slide),
                                  child: Transform.scale(scale: scale, child: Opacity(opacity: (0.25 + t * 1.2).clamp(0, 1), child: child)),
                                );
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                width: previewWidth,
                                child: RepaintBoundary(
                                  key: _previewKey,
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 12, right: 4, bottom: 4),
                                    child: PhotoStripCard(
                                      strip: _previewStrip,
                                      size: StripSize.preview,
                                      playBts: _playBts,
                                      forceStatic: _forceStatic,
                                      showPin: true,
                                      editableTags: widget.isVipUser && _taggedFriends.isNotEmpty,
                                      onMoveTag: (uid, x, y) => setState(() {
                                        _taggedFriends = [for (final t in _taggedFriends) t.userId == uid ? t.copyWith(x: x, y: y) : t];
                                      }),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ]),
                  ),
                ),
                if (widget.isVipUser && _taggedFriends.isNotEmpty)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 260),
                    child: Text(
                      'Mẹo: Kéo các avatar nhỏ trên ảnh để đặt đúng vị trí bạn thích',
                      textAlign: TextAlign.center,
                      style: Neo.sans(size: 10.5, weight: FontWeight.w600, color: Neo.zinc500),
                    ),
                  ),
                if (_toast != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 280),
                      child: NeoToast(key: ValueKey(_toast), message: _toast!, radius: 12),
                    ),
                  ),
              ]),
            ),
          ),
        ),

        // Bàn tuỳ chỉnh studio
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.55),
          child: Container(
            decoration: const BoxDecoration(color: Neo.card, border: Border(top: BorderSide(color: Neo.ink, width: 2))),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                LayoutBuilder(
                  builder: (context, c) => NeoSegmented<_StudioTab>(
                    value: _activeTab,
                    onChanged: (t) => setState(() => _activeTab = t),
                    items: [
                      (_StudioTab.frame, 'Khung', c.maxWidth >= 360 ? LucideIcons.frame : null),
                      (_StudioTab.text, 'Chữ & Ngày', c.maxWidth >= 360 ? LucideIcons.type : null),
                      (_StudioTab.pin, 'Ghim treo', c.maxWidth >= 360 ? LucideIcons.paperclip : null),
                      (_StudioTab.publish, 'Gửi & Thẻ', c.maxWidth >= 360 ? LucideIcons.users : null),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: KeyedSubtree(key: ValueKey(_activeTab), child: _buildPanel()),
                ),
                const SizedBox(height: 14),
                Row(children: [
                  NeoButton.big(
                    onTap: _handleDownloadPng,
                    color: retro.accent2,
                    tooltip: 'Lưu ảnh PNG về máy',
                    child: IconText(icon: LucideIcons.download, iconSize: 16, text: 'Ảnh', style: Neo.sans(size: 12, weight: FontWeight.w900)),
                  ),
                  const SizedBox(width: 8),
                  NeoButton.big(
                    onTap: _handleDownloadBts,
                    tooltip: 'Lưu video hậu trường về máy',
                    child: IconText(icon: LucideIcons.video, iconSize: 16, text: 'Video', style: Neo.sans(size: 12, weight: FontWeight.w900)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: NeoButton.big(
                      onTap: _handlePublish,
                      color: retro.accent,
                      child: IconText(
                        icon: LucideIcons.send,
                        text: _visibility == StripVisibility.selected ? 'Gửi riêng (${_selectedRecipientIds.length})' : 'Ghim lên tường',
                        style: Neo.sans(size: 12, weight: FontWeight.w900),
                      ),
                    ),
                  ),
                ]),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _buildPanel() {
    final retro = context.retro;
    switch (_activeTab) {
      case _StudioTab.frame:
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(4),
          clipBehavior: Clip.none,
          child: Row(children: [
            for (final preset in framePresets) ...[
              Stack(clipBehavior: Clip.none, children: [
                NeoButton(
                  onTap: () {
                    if (preset.isVip && !widget.isVipUser) {
                      widget.onOpenVip();
                      return;
                    }
                    setState(() => _frame = preset.id);
                  },
                  color: _frame == preset.id ? retro.accent : Colors.white,
                  radius: 12,
                  padding: const EdgeInsets.all(8),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: preset.swatchColor,
                        gradient: preset.swatchGradient,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Neo.ink, width: 1),
                      ),
                      child: preset.id == FrameStyleId.dinerChecker
                          ? ClipRRect(borderRadius: BorderRadius.circular(7), child: const CustomPaint(painter: CheckerPainter(tile: 5)))
                          : null,
                    ),
                    const SizedBox(height: 6),
                    Text(preset.label, style: Neo.sans(size: 10, weight: FontWeight.w700)),
                  ]),
                ),
                if (preset.isVip)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: VipBadge(size: 18, color: retro.tag, icon: LucideIcons.crown),
                  ),
              ]),
              const SizedBox(width: 10),
            ],
          ]),
        );

      case _StudioTab.text:
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          NeoBox(
            color: Colors.white,
            radius: 12,
            borderWidth: 1.6,
            shadow: 2,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: NeoTextField(
              controller: _captionCtrl,
              hint: 'Viết dòng ghi chú in lên viền ảnh...',
              maxLength: 46,
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            NeoBox(
              color: Colors.white,
              radius: 8,
              borderWidth: 1.6,
              shadow: 2,
              padding: const EdgeInsets.all(2),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                for (final (id, label) in const [
                  (CaptionFontId.hand, 'Viết tay'),
                  (CaptionFontId.mono, 'LED'),
                  (CaptionFontId.sans, 'Gọn'),
                ])
                  GestureDetector(
                    onTap: () => setState(() => _captionFont = id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _captionFont == id ? retro.accent : Colors.transparent,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: _captionFont == id ? Neo.ink : Colors.transparent, width: 1),
                      ),
                      child: Text(label,
                          style: Neo.sans(size: 11, weight: FontWeight.w700, color: _captionFont == id ? Neo.ink : Neo.zinc700)),
                    ),
                  ),
              ]),
            ),
            SizedBox(
              width: 120,
              child: NeoBox(
                color: Colors.white,
                radius: 8,
                borderWidth: 1.6,
                shadow: 2,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                child: Row(children: [
                  const Icon(LucideIcons.mapPin, size: 14, color: Neo.ink),
                  const SizedBox(width: 6),
                  Expanded(
                    child: NeoTextField(
                      controller: _locationCtrl,
                      hint: 'SAIGON',
                      maxLength: 16,
                      capitalization: TextCapitalization.characters,
                      onChanged: (_) => setState(() {}),
                      style: Neo.mono(size: 11, weight: FontWeight.w700),
                    ),
                  ),
                ]),
              ),
            ),
            NeoButton(
              onTap: () => setState(() => _showDateStamp = !_showDateStamp),
              color: _showDateStamp ? retro.accent2 : Colors.white,
              radius: 8,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: IconText(icon: LucideIcons.calendar, iconSize: 12, text: 'Ngày', style: Neo.sans(size: 11, weight: FontWeight.w700)),
            ),
          ]),
        ]);

      case _StudioTab.pin:
        return GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 2.6,
          children: [
            for (final p in pinPresets)
              NeoButton(
                onTap: () {
                  if (p.isVip && !widget.isVipUser) {
                    widget.onOpenVip();
                    return;
                  }
                  setState(() => _pin = p.id);
                },
                color: _pin == p.id ? retro.accent2 : Colors.white,
                radius: 12,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Row(children: [
                  Expanded(child: Text(p.label, overflow: TextOverflow.ellipsis, style: Neo.sans(size: 11, weight: FontWeight.w700))),
                  if (p.isVip) const Icon(LucideIcons.crown, size: 12, color: Neo.ink),
                ]),
              ),
          ],
        );

      case _StudioTab.publish:
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
              child: NeoButton(
                onTap: () => setState(() => _visibility = StripVisibility.all),
                color: _visibility == StripVisibility.all ? retro.accent : Colors.white,
                radius: 12,
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: IconText(icon: LucideIcons.globe, text: 'Mọi bạn bè', style: Neo.sans(size: 11, weight: FontWeight.w800)),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: NeoButton(
                onTap: () => setState(() => _visibility = StripVisibility.selected),
                color: _visibility == StripVisibility.selected ? retro.accent2 : Colors.white,
                radius: 12,
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: IconText(icon: LucideIcons.lock, text: 'Gửi từng người', style: Neo.sans(size: 11, weight: FontWeight.w800)),
              ),
            ),
          ]),
          if (_visibility == StripVisibility.selected) ...[
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.all(4),
              child: Row(children: [
                for (final f in widget.friends) ...[
                  _FriendChip(
                    friend: f,
                    active: _selectedRecipientIds.contains(f.id),
                    activeColor: retro.accent2,
                    trailing: _selectedRecipientIds.contains(f.id) ? LucideIcons.check : null,
                    onTap: () => _toggleRecipient(f.id),
                  ),
                  const SizedBox(width: 6),
                ],
              ]),
            ),
          ],
          const SizedBox(height: 10),
          // Tính năng VIP: gắn thẻ bạn bè & đồng bộ lên tường của họ
          NeoBox(
            color: Neo.noteYellow,
            radius: 12,
            borderWidth: 1.6,
            shadow: 2,
            padding: const EdgeInsets.all(8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                const Icon(LucideIcons.tag, size: 12, color: Neo.zinc900),
                const SizedBox(width: 4),
                Flexible(
                  child: Text('Gắn thẻ & lưu vào tường bạn',
                      overflow: TextOverflow.ellipsis, style: Neo.sans(size: 10.5, weight: FontWeight.w800, color: Neo.zinc900)),
                ),
                if (widget.isVipUser && _taggedFriends.isNotEmpty) ...[
                  const SizedBox(width: 4),
                  NeoPill(color: retro.tag, child: Text('${_taggedFriends.length}', style: Neo.mono(size: 9))),
                ],
                const Spacer(),
                NeoPill(
                  color: retro.accent,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: IconText(icon: LucideIcons.crown, iconSize: 10, gap: 2, text: 'VIP', style: Neo.mono(size: 8.5)),
                ),
              ]),
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.all(4),
                child: Row(children: [
                  for (final f in widget.friends) ...[
                    () {
                      final tagged = widget.isVipUser && _taggedFriends.any((t) => t.userId == f.id);
                      return _FriendChip(
                        friend: f,
                        active: tagged,
                        activeColor: retro.tag,
                        small: true,
                        trailing: tagged ? LucideIcons.check : (!widget.isVipUser ? LucideIcons.lock : null),
                        onTap: () => _toggleTaggedFriend(f),
                      );
                    }(),
                    const SizedBox(width: 6),
                  ],
                ]),
              ),
            ]),
          ),
        ]);
    }
  }
}

class _FriendChip extends StatelessWidget {
  final UserProfile friend;
  final bool active;
  final Color activeColor;
  final IconData? trailing;
  final bool small;
  final VoidCallback onTap;

  const _FriendChip({
    required this.friend,
    required this.active,
    required this.activeColor,
    required this.onTap,
    this.trailing,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    return NeoButton(
      onTap: onTap,
      color: active ? activeColor : Colors.white,
      padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: small ? 18 : 20,
          height: small ? 18 : 20,
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Neo.ink, width: 1)),
          child: ClipOval(child: PhotoImage(friend.avatar)),
        ),
        const SizedBox(width: 6),
        Text(friend.name.split(' ').last, style: Neo.sans(size: small ? 10.5 : 11, weight: FontWeight.w700)),
        if (trailing != null) ...[const SizedBox(width: 4), Icon(trailing, size: trailing == LucideIcons.lock ? 10 : 12, color: Neo.ink)],
      ]),
    );
  }
}
