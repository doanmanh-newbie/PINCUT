import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/booth.dart';
import '../theme/neo.dart';
import '../widgets/neo_widgets.dart';
import '../widgets/qr_code.dart';

enum _ModalTab { friends, search, qr }

/// Danh sách bạn bè + tìm theo tên + vé QR (chuyển từ FriendsQrModal.tsx)
class FriendsQrModal extends StatefulWidget {
  final UserProfile currentUser;
  final List<UserProfile> friends;
  final List<UserProfile> suggestions;
  final VoidCallback onClose;
  final ValueChanged<UserProfile> onAddFriend;
  final ValueChanged<String> onAddByUsername;
  final ValueChanged<String> onVisitWall;

  const FriendsQrModal({
    super.key,
    required this.currentUser,
    required this.friends,
    required this.suggestions,
    required this.onClose,
    required this.onAddFriend,
    required this.onAddByUsername,
    required this.onVisitWall,
  });

  @override
  State<FriendsQrModal> createState() => _FriendsQrModalState();
}

class _FriendsQrModalState extends State<FriendsQrModal> {
  _ModalTab _tab = _ModalTab.friends;
  final _queryCtrl = TextEditingController();
  bool _copiedLink = false;
  String? _scanSuccess;
  final List<Timer> _timers = [];

  String get _profileLink => 'https://pincut.app/u/${widget.currentUser.username}';
  String get _query => _queryCtrl.text;

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    _queryCtrl.dispose();
    super.dispose();
  }

  void _later(int ms, VoidCallback fn) => _timers.add(Timer(Duration(milliseconds: ms), () {
        if (mounted) setState(fn);
      }));

  List<UserProfile> get _filteredSuggestions {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return widget.suggestions;
    return widget.suggestions.where((u) => u.name.toLowerCase().contains(q) || u.username.toLowerCase().contains(q)).toList();
  }

  void _handleCopyLink() {
    Clipboard.setData(ClipboardData(text: _profileLink));
    setState(() => _copiedLink = true);
    _later(2000, () => _copiedLink = false);
  }

  void _handleSimulateQrScan() {
    if (widget.suggestions.isNotEmpty) {
      final next = widget.suggestions.first;
      widget.onAddFriend(next);
      setState(() => _scanSuccess = 'Đã quét QR & kết bạn với ${next.name} (@${next.username})!');
    } else {
      final handle = 'banthan.${10 + math.Random().nextInt(89)}';
      widget.onAddByUsername(handle);
      setState(() => _scanSuccess = 'Đã quét QR & kết nối với @$handle!');
    }
    _later(3000, () => _scanSuccess = null);
  }

  void _handleCustomUsernameSubmit() {
    final clean = _query.trim().replaceFirst(RegExp(r'^@'), '');
    if (clean.isEmpty) return;
    final matched = widget.suggestions.where((u) => u.username.toLowerCase() == clean.toLowerCase()).firstOrNull;
    if (matched != null) {
      widget.onAddFriend(matched);
    } else {
      widget.onAddByUsername(clean);
    }
    _queryCtrl.clear();
    setState(() => _tab = _ModalTab.friends);
  }

  @override
  Widget build(BuildContext context) {
    final retro = context.retro;
    return NeoSheet(
      onDismiss: widget.onClose,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // Tay nắm kéo + tiêu đề
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: BoxDecoration(color: retro.accent2, border: const Border(bottom: BorderSide(color: Neo.ink, width: 2))),
          child: Column(children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Neo.ink.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(99))),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: Text('Bạn bè & Kết bạn QR', style: Neo.sans(size: 16, weight: FontWeight.w800))),
              NeoIconButton(icon: LucideIcons.x, size: 32, iconSize: 16, tooltip: 'Đóng', onTap: widget.onClose),
            ]),
            const SizedBox(height: 12),
            NeoSegmented<_ModalTab>(
              value: _tab,
              background: Neo.card,
              onChanged: (t) => setState(() => _tab = t),
              style: Neo.sans(size: 12, weight: FontWeight.w800),
              items: [
                (_ModalTab.friends, 'Bạn bè (${widget.friends.length})', null),
                (_ModalTab.search, 'Tìm theo tên', null),
                (_ModalTab.qr, 'QR & Link', null),
              ],
            ),
          ]),
        ),

        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: KeyedSubtree(key: ValueKey(_tab), child: _buildContent()),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _personRow(UserProfile p, Widget action, {bool showVip = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: NeoBox(
        color: Colors.white,
        radius: 16,
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          NeoAvatar(
            src: p.avatar,
            size: 40,
            borderWidth: 1.5,
            badge: showVip && p.isVip ? VipBadge(size: 16, color: context.retro.tag, icon: LucideIcons.crown) : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name, overflow: TextOverflow.ellipsis, style: Neo.sans(size: 14, weight: FontWeight.w700, color: Neo.zinc900)),
              Text('@${p.username}', overflow: TextOverflow.ellipsis, style: Neo.sans(size: 12, color: Neo.zinc500)),
            ]),
          ),
          const SizedBox(width: 8),
          action,
        ]),
      ),
    );
  }

  Widget _buildContent() {
    final retro = context.retro;
    switch (_tab) {
      case _ModalTab.friends:
        return Column(children: [
          for (final f in widget.friends)
            _personRow(
              f,
              NeoButton(
                onTap: () {
                  widget.onVisitWall(f.id);
                  widget.onClose();
                },
                color: retro.accent2,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: IconText(
                  text: 'Xem tường',
                  trailing: LucideIcons.externalLink,
                  iconSize: 12,
                  style: Neo.sans(size: 11, weight: FontWeight.w800),
                ),
              ),
              showVip: true,
            ),
        ]);

      case _ModalTab.search:
        final suggestions = _filteredSuggestions;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
              child: NeoBox(
                color: Colors.white,
                radius: 16,
                borderWidth: 1.6,
                shadow: 2,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: Row(children: [
                  const Icon(LucideIcons.search, size: 16, color: Neo.ink),
                  const SizedBox(width: 8),
                  Expanded(
                    child: NeoTextField(
                      controller: _queryCtrl,
                      hint: 'Nhập tên hoặc @username...',
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _handleCustomUsernameSubmit(),
                    ),
                  ),
                ]),
              ),
            ),
            const SizedBox(width: 8),
            NeoButton.big(
              onTap: _query.trim().isEmpty ? null : _handleCustomUsernameSubmit,
              color: retro.accent,
              radius: 16,
              child: Text('Kết bạn', style: Neo.sans(size: 12, weight: FontWeight.w800)),
            ),
          ]),
          const SizedBox(height: 12),
          Text('GỢI Ý QUANH BẠN', style: Neo.mono(size: 10, color: Neo.zinc700, letterSpacing: 0.5)),
          const SizedBox(height: 12),
          if (suggestions.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Neo.ink, width: 1),
              ),
              child: Text(
                'Bấm nút “Kết bạn” để thêm nhanh @${_query.trim().replaceFirst(RegExp(r'^@'), '')}',
                textAlign: TextAlign.center,
                style: Neo.sans(size: 12, weight: FontWeight.w600, color: Neo.zinc600),
              ),
            )
          else
            for (final p in suggestions)
              _personRow(
                p,
                NeoButton(
                  onTap: () => widget.onAddFriend(p),
                  color: retro.tag,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: IconText(icon: LucideIcons.userPlus, text: 'Thêm', style: Neo.sans(size: 12, weight: FontWeight.w800)),
                ),
              ),
        ]);

      case _ModalTab.qr:
        final me = widget.currentUser;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300),
            child: Column(children: [
              // Vé photobooth sưu tầm có mã QR
              NeoBox(
                color: Colors.white,
                radius: 22,
                padding: const EdgeInsets.all(20),
                child: Column(children: [
                  Container(
                    padding: const EdgeInsets.only(bottom: 12),
                    decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Neo.ink, width: 1))),
                    child: Row(children: [
                      NeoPill(
                        color: retro.tag,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        child: Text('PINCUT TICKET', style: Neo.mono(size: 10, letterSpacing: 1.6)),
                      ),
                      const Spacer(),
                      const Icon(LucideIcons.qrCode, size: 16, color: Neo.ink),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  NeoAvatar(src: me.avatar, size: 48, shadow: 2),
                  const SizedBox(height: 6),
                  Text(me.name, style: Neo.sans(size: 16, weight: FontWeight.w800, color: Neo.zinc900)),
                  Text('@${me.username}', style: Neo.mono(size: 12, weight: FontWeight.w700, color: Neo.zinc500)),
                  const SizedBox(height: 16),
                  NeoBox(
                    color: Colors.white,
                    radius: 16,
                    borderWidth: 1.6,
                    shadow: 2,
                    padding: const EdgeInsets.all(12),
                    child: QrCodeView(seed: me.qrCodeSeed, size: 156),
                  ),
                  const SizedBox(height: 16),
                  Text('QUÉT MÃ ĐỂ XEM TƯỜNG ẢNH & KẾT BẠN',
                      textAlign: TextAlign.center, style: Neo.mono(size: 10, weight: FontWeight.w400, color: Neo.zinc600)),
                ]),
              ),
              if (_scanSuccess != null) ...[
                const SizedBox(height: 12),
                SizedBox(width: double.infinity, child: NeoToast(message: _scanSuccess!, radius: 12)),
              ],
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                  child: NeoButton.big(
                    onTap: _handleCopyLink,
                    color: _copiedLink ? retro.tag : retro.accent2,
                    child: IconText(
                      icon: _copiedLink ? LucideIcons.check : LucideIcons.copy,
                      iconSize: 16,
                      gap: 6,
                      text: _copiedLink ? 'Đã chép link' : 'Chép QR Link',
                      style: Neo.sans(size: 12, weight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: NeoButton.big(
                    onTap: _handleSimulateQrScan,
                    color: retro.accent,
                    child: IconText(
                      icon: LucideIcons.scanLine,
                      iconSize: 16,
                      gap: 6,
                      text: 'Quét QR bạn',
                      style: Neo.sans(size: 12, weight: FontWeight.w800),
                    ),
                  ),
                ),
              ]),
            ]),
          ),
        );
    }
  }
}
