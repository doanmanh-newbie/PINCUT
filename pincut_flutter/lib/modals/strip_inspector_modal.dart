import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/booth_presets.dart';
import '../models/booth.dart';
import '../theme/neo.dart';
import '../utils/strip_exporter.dart';
import '../widgets/neo_widgets.dart';
import '../widgets/photo_strip_card.dart';
import '../widgets/wall_background.dart';

const _reactionMeta = [
  (ReactionType.heart, 'Yêu thích', LucideIcons.heart),
  (ReactionType.sparkle, 'Xinh xỉu', LucideIcons.sparkles),
  (ReactionType.flame, 'Cháy', LucideIcons.flame),
  (ReactionType.star, 'Đỉnh', LucideIcons.star),
  (ReactionType.camera, 'Pose đẹp', LucideIcons.camera),
];

/// Xem chi tiết dải ảnh: BTS, lật mặt sau, cảm xúc, lời nhắn, lưu ảnh (chuyển từ StripInspectorModal.tsx)
class StripInspectorModal extends StatefulWidget {
  final PhotoStrip strip;
  final bool isVipUser;
  final VoidCallback onClose;
  final void Function(String stripId, ReactionType type) onToggleReaction;
  final void Function(String stripId, String text) onAddNote;
  final ValueChanged<String>? onVisitWall;

  const StripInspectorModal({
    super.key,
    required this.strip,
    required this.isVipUser,
    required this.onClose,
    required this.onToggleReaction,
    required this.onAddNote,
    this.onVisitWall,
  });

  @override
  State<StripInspectorModal> createState() => _StripInspectorModalState();
}

class _StripInspectorModalState extends State<StripInspectorModal> {
  bool _isFlipped = false;
  bool _playBts = false;
  bool _forceStatic = false;
  final _noteCtrl = TextEditingController();
  String? _exportStatus;
  Timer? _statusTimer;
  final _cardKey = GlobalKey();

  PhotoStrip get strip => widget.strip;

  @override
  void dispose() {
    _statusTimer?.cancel();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _setStatus(String msg, [int? clearAfterMs]) {
    _statusTimer?.cancel();
    setState(() => _exportStatus = msg);
    if (clearAfterMs != null) {
      _statusTimer = Timer(Duration(milliseconds: clearAfterMs), () {
        if (mounted) setState(() => _exportStatus = null);
      });
    }
  }

  Future<void> _handleDownloadPng() async {
    final wasFlipped = _isFlipped;
    if (wasFlipped) setState(() => _isFlipped = false);
    _setStatus('Đang xuất ảnh PNG...');
    if (wasFlipped) await Future.delayed(const Duration(milliseconds: 520));
    final ok = await exportStripAsPng(_cardKey, strip, widget.isVipUser);
    if (!mounted) return;
    _setStatus(
      ok
          ? (widget.isVipUser ? 'Đã lưu ảnh 4K (Không watermark)!' : 'Đã lưu dải ảnh PNG về máy!')
          : 'Không thể lưu ảnh trên thiết bị này.',
      2600,
    );
  }

  Future<void> _handleDownloadVideo() async {
    _setStatus('Đang kết xuất video BTS...');
    final ok = await exportBtsVideoClip(strip);
    if (!mounted) return;
    _setStatus(ok ? 'Đã lưu video BTS (.gif) về máy!' : 'Trình duyệt không hỗ trợ xuất video.', 2800);
  }

  void _submitNote() {
    final text = _noteCtrl.text.trim();
    if (text.isEmpty) return;
    widget.onAddNote(strip.id, text);
    _noteCtrl.clear();
    setState(() => _isFlipped = true);
  }

  void _visit(String uid) {
    if (widget.onVisitWall == null) return;
    widget.onVisitWall!(uid);
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final retro = context.retro;
    final inspectWidth = getStripOuterWidth(strip.layout, strip.orientation, strip.isVideoClip, StripSize.inspect);
    final isLivePlaying = !_forceStatic && (_playBts || strip.isVideoClip);

    return Material(
      color: Neo.surface,
      child: Column(children: [
        // Đầu trang
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: const BoxDecoration(color: Neo.card, border: Border(bottom: BorderSide(color: Neo.ink, width: 2))),
          child: Row(children: [
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _visit(strip.ownerId),
                child: Row(children: [
                  NeoAvatar(src: strip.ownerAvatar, size: 36, shadow: 2),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Flexible(child: Text(strip.ownerName, overflow: TextOverflow.ellipsis, style: Neo.sans(size: 14, weight: FontWeight.w700, height: 1))),
                        if (strip.isCollab && strip.collabPartnerName != null) ...[
                          const SizedBox(width: 6),
                          NeoPill(
                            color: retro.tag,
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            child: Text('× ${strip.collabPartnerName}', style: Neo.mono(size: 9)),
                          ),
                        ],
                      ]),
                      const SizedBox(height: 2),
                      Text('@${strip.ownerUsername} · ${strip.createdAtLabel}', style: Neo.sans(size: 11, color: Neo.zinc600)),
                    ]),
                  ),
                ]),
              ),
            ),
            NeoIconButton(icon: LucideIcons.x, size: 36, iconSize: 20, tooltip: 'Đóng', onTap: widget.onClose),
          ]),
        ),

        // Khu vực hiển thị với hiệu ứng lật 3D
        Expanded(
          child: WallSurface(
            theme: WallThemeId.plaster,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Center(
                child: SizedBox(
                  width: math.max(inspectWidth, 240),
                  child: Column(children: [
                    // Nút chế độ
                    Wrap(spacing: 8, alignment: WrapAlignment.center, children: [
                      NeoButton(
                        onTap: () => setState(() {
                          _isFlipped = false;
                          if (strip.isVideoClip) {
                            _forceStatic = !_forceStatic;
                          } else {
                            _playBts = !_playBts;
                          }
                        }),
                        color: isLivePlaying && !_isFlipped ? retro.tag : retro.accent2,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(LucideIcons.play, size: 14, color: Neo.ink, fill: 1),
                          const SizedBox(width: 6),
                          Text(
                            strip.isVideoClip
                                ? (!_forceStatic && !_isFlipped ? 'Đang chạy Video' : 'Xem Video')
                                : (_playBts && !_isFlipped ? 'Đang phát BTS' : 'Xem Video BTS'),
                            style: Neo.sans(size: 12, weight: FontWeight.w800),
                          ),
                        ]),
                      ),
                      NeoButton(
                        onTap: () => setState(() => _isFlipped = !_isFlipped),
                        color: _isFlipped ? retro.accent : Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        child: IconText(
                          icon: LucideIcons.rotateCw,
                          text: _isFlipped ? 'Mặt trước ảnh' : 'Mặt sau (${strip.notes.length})',
                          style: Neo.sans(size: 12, weight: FontWeight.w800),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 12),

                    // Dải ảnh lật được
                    SizedBox(
                      width: inspectWidth,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(end: _isFlipped ? 1 : 0),
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeInOut,
                        builder: (context, t, _) {
                          final angle = t * math.pi;
                          final showBack = t > 0.5;
                          final front = RepaintBoundary(
                            key: _cardKey,
                            child: PhotoStripCard(
                              strip: strip,
                              size: StripSize.inspect,
                              playBts: _playBts,
                              forceStatic: _forceStatic,
                              showPin: false,
                              onClickTaggedFriend: widget.onVisitWall != null ? _visit : null,
                            ),
                          );
                          return Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.identity()
                              ..setEntry(3, 2, 1 / 1100)
                              ..rotateY(angle),
                            child: Stack(children: [
                              Visibility(visible: !showBack, maintainState: true, maintainAnimation: true, maintainSize: true, child: front),
                              if (showBack)
                                Positioned.fill(
                                  child: Transform(
                                    alignment: Alignment.center,
                                    transform: Matrix4.identity()..rotateY(math.pi),
                                    child: _buildBackside(),
                                  ),
                                ),
                            ]),
                          );
                        },
                      ),
                    ),

                    // Hàng chế độ hiển thị & bạn được gắn thẻ
                    const SizedBox(height: 12),
                    Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.center, children: [
                      NeoPill(
                        color: strip.visibility == StripVisibility.selected ? retro.accent2 : Colors.white,
                        borderWidth: 1.6,
                        shadow: 2,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        child: strip.visibility == StripVisibility.selected
                            ? IconText(
                                icon: LucideIcons.lock,
                                iconSize: 12,
                                text: 'Gửi riêng (${strip.recipientIds?.length ?? 1} bạn)',
                                style: Neo.sans(size: 10, weight: FontWeight.w700),
                              )
                            : IconText(icon: LucideIcons.globe, iconSize: 12, text: 'Tất cả bạn bè', style: Neo.sans(size: 10, weight: FontWeight.w700)),
                      ),
                      for (final tag in strip.taggedFriends)
                        NeoButton(
                          onTap: () => _visit(tag.userId),
                          color: retro.tag,
                          padding: const EdgeInsets.fromLTRB(2, 2, 8, 2),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            NeoAvatar(src: tag.avatar, size: 16, borderWidth: 1),
                            const SizedBox(width: 4),
                            const Icon(LucideIcons.tag, size: 10, color: Neo.ink),
                            const SizedBox(width: 4),
                            Text(tag.name, style: Neo.sans(size: 10, weight: FontWeight.w700)),
                          ]),
                        ),
                    ]),
                  ]),
                ),
              ),
            ),
          ),
        ),

        if (_exportStatus != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SizedBox(width: double.infinity, child: NeoToast(key: ValueKey(_exportStatus), message: _exportStatus!, radius: 12)),
          ),

        // Thanh tương tác dưới cùng
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          decoration: const BoxDecoration(color: Neo.card, border: Border(top: BorderSide(color: Neo.ink, width: 2))),
          child: Column(children: [
            Row(children: [
              for (var i = 0; i < _reactionMeta.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                () {
                  final (type, label, icon) = _reactionMeta[i];
                  final existing = strip.reactions.where((r) => r.type == type).firstOrNull;
                  final active = existing?.reactedByMe ?? false;
                  return Expanded(
                    child: NeoButton(
                      onTap: () => widget.onToggleReaction(strip.id, type),
                      color: active ? Neo.coral : Colors.white,
                      tooltip: label,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(icon, size: 14, color: Neo.ink, fill: active ? 1 : 0),
                        const SizedBox(width: 4),
                        Text('${existing?.count ?? 0}', style: Neo.sans(size: 12, weight: FontWeight.w800)),
                      ]),
                    ),
                  );
                }(),
              ],
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: NeoBox(
                  color: Colors.white,
                  radius: 999,
                  borderWidth: 1.6,
                  shadow: 2,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                  child: NeoTextField(
                    controller: _noteCtrl,
                    hint: 'Viết lời nhắn lên mặt sau tấm ảnh...',
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _submitNote(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              NeoIconButton(
                icon: LucideIcons.send,
                size: 34,
                color: retro.accent,
                tooltip: 'Gửi lời nhắn',
                onTap: _noteCtrl.text.trim().isEmpty ? null : _submitNote,
              ),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: NeoButton.big(
                  onTap: _handleDownloadPng,
                  color: retro.accent2,
                  child: IconText(
                    icon: LucideIcons.download,
                    text: 'Lưu ảnh ${widget.isVipUser ? '4K' : 'HD'}',
                    style: Neo.sans(size: 12, weight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: NeoButton.big(
                  onTap: _handleDownloadVideo,
                  child: IconText(icon: LucideIcons.video, text: 'Lưu Video BTS', style: Neo.sans(size: 12, weight: FontWeight.w800)),
                ),
              ),
            ]),
          ]),
        ),
      ]),
    );
  }

  /// Mặt sau giấy ảnh với lời nhắn viết tay
  Widget _buildBackside() {
    final retro = context.retro;
    final layout = getEffectiveLayout(strip.layout, strip.orientation);
    final frame = getFramePreset(strip.frame);
    final filter = getFilterPreset(strip.filter);

    Widget meta(String k, String v) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(k, style: Neo.mono(size: 9, weight: FontWeight.w400, color: Neo.zinc600)),
          Text(v, style: Neo.mono(size: 10, weight: FontWeight.w400)),
        ]);

    return NeoBox(
      radius: 8,
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(
                padding: const EdgeInsets.only(bottom: 10),
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Neo.ink, width: 1))),
                child: Row(children: [
                  Flexible(
                    child: NeoPill(
                      color: retro.tag,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      child: Text('PINCUT PAPER · BACKSIDE', overflow: TextOverflow.ellipsis, style: Neo.mono(size: 9, letterSpacing: 0.9)),
                    ),
                  ),
                  const Spacer(),
                  const Icon(LucideIcons.film, size: 16, color: Neo.ink),
                ]),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Neo.ink, width: 1),
                ),
                child: Column(children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: meta('LAYOUT', layout.label)),
                    Expanded(child: meta('KHUNG', frame.label)),
                  ]),
                  const SizedBox(height: 8),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: meta('MÀU FILM', filter.label)),
                    Expanded(child: meta('NGÀY CHỤP', strip.dateStamp)),
                  ]),
                ]),
              ),
              const SizedBox(height: 16),
              Text(
                'Lời nhắn viết tay từ bạn bè (${strip.notes.length})'.toUpperCase(),
                style: Neo.sans(size: 11, weight: FontWeight.w700, letterSpacing: 0.5),
              ),
              const SizedBox(height: 8),
              if (strip.notes.isEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Neo.ink, width: 1),
                  ),
                  child: Text(
                    'Chưa có lời nhắn nào. Viết vài dòng lên mặt sau tấm ảnh nhé!',
                    textAlign: TextAlign.center,
                    style: Neo.hand(size: 16, color: Neo.zinc600),
                  ),
                )
              else
                for (final note in strip.notes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: NeoBox(
                      color: Neo.noteYellow,
                      radius: 8,
                      borderWidth: 1.6,
                      shadow: 2,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('“${note.text}”', style: Neo.hand(size: 16, color: Neo.zinc800, height: 1.35)),
                        const SizedBox(height: 4),
                        Text('— ${note.authorName} · ${note.createdAt}',
                            style: Neo.sans(size: 10, weight: FontWeight.w600, color: const Color(0xB392400E))),
                      ]),
                    ),
                  ),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text('PRINTED ON PINCUT ARCHIVE',
              textAlign: TextAlign.center, style: Neo.mono(size: 9, weight: FontWeight.w400, color: Neo.zinc600, letterSpacing: 2)),
        ),
      ]),
    );
  }
}
