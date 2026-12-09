import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/booth_presets.dart';
import 'data/mock_data.dart';
import 'modals/friends_qr_modal.dart';
import 'modals/print_studio_modal.dart';
import 'modals/settings_modal.dart';
import 'modals/strip_inspector_modal.dart';
import 'modals/vip_modal.dart';
import 'models/booth.dart';
import 'screens/booth_camera_view.dart';
import 'screens/friends_ribbon_view.dart';
import 'screens/wall_view.dart';
import 'theme/neo.dart';
import 'widgets/neo_widgets.dart';
import 'widgets/wall_background.dart';

const _retroThemeStorageKey = 'pincut-retro-theme';

class PincutApp extends StatelessWidget {
  const PincutApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PINCUT — Photobooth Wall cho Hội Bạn Thân',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: Neo.surface,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFFFD12E), surface: Neo.surface),
        textTheme: TextTheme(bodyMedium: Neo.sans()),
        tooltipTheme: TooltipThemeData(
          decoration: BoxDecoration(color: Neo.ink, borderRadius: BorderRadius.circular(8)),
          textStyle: Neo.sans(size: 11, weight: FontWeight.w600, color: Colors.white),
          waitDuration: const Duration(milliseconds: 600),
        ),
        textSelectionTheme: const TextSelectionThemeData(cursorColor: Neo.ink, selectionColor: Color(0x55FFE135)),
      ),
      home: const AppShell(),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  AppTab _activeTab = AppTab.booth;
  AppRetroThemeId _retroTheme = AppRetroThemeId.yellow;
  List<UserProfile> _users = List.of(initialUsers);
  List<UserProfile> _suggestions = List.of(directorySuggestions);
  List<PhotoStrip> _strips = List.of(initialStrips);
  List<CollabDraft> _collabDrafts = List.of(initialCollabDrafts);

  // Trạng thái điều hướng phụ
  String _selectedWallUserId = currentUserId;
  String? _shootTargetFriendId;
  CollabDraft? _activeCollab;

  // Modal / lớp phủ
  PhotoStrip? _draftStrip;
  String? _inspectedStripId;
  bool _showFriendsModal = false;
  bool _showVipModal = false;
  bool _showSettingsModal = false;
  String? _toastMsg;
  Timer? _toastTimer;

  @override
  void initState() {
    super.initState();
    _loadRetroTheme();
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadRetroTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_retroThemeStorageKey);
      final match = AppRetroThemeId.values.where((t) => t.name == saved);
      if (match.isNotEmpty && mounted) setState(() => _retroTheme = match.first);
    } catch (_) {
      // bỏ qua lỗi lưu trữ
    }
  }

  Future<void> _saveRetroTheme(AppRetroThemeId id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_retroThemeStorageKey, id.name);
    } catch (_) {}
  }

  UserProfile get _currentUser => _users.firstWhere((u) => u.id == currentUserId, orElse: () => _users.first);
  List<UserProfile> get _friends => _users.where((u) => u.id != currentUserId).toList();
  PhotoStrip? get _inspectedStrip =>
      _inspectedStripId == null ? null : _strips.where((s) => s.id == _inspectedStripId).firstOrNull;
  UserProfile? get _targetFriend => _friends.where((f) => f.id == _shootTargetFriendId).firstOrNull;

  void _notify(String msg) {
    _toastTimer?.cancel();
    setState(() => _toastMsg = msg);
    _toastTimer = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _toastMsg = null);
    });
  }

  // ---------------- Xử lý sự kiện ----------------

  void _handleToggleVip() {
    final wasVip = _currentUser.isVip;
    setState(() {
      _users = [for (final u in _users) u.id == currentUserId ? u.copyWith(isVip: !u.isVip) : u];
    });
    _notify(wasVip ? 'Đã chuyển về bản Thường' : 'Đã mở khóa PINCUT+ VIP (Demo)!');
  }

  void _handleChangeMyWallTheme(WallThemeId theme) {
    setState(() {
      _users = [for (final u in _users) u.id == currentUserId ? u.copyWith(wallTheme: theme) : u];
    });
  }

  void _handleSelectRetroTheme(AppRetroThemeId id) {
    setState(() => _retroTheme = id);
    _saveRetroTheme(id);
    _notify('Đã đổi khung màu ${getAppRetroTheme(id).label}!');
  }

  void _handlePublishStrip(PhotoStrip finalStrip) {
    final stripToSave = finalStrip.copyWith(
      ownerId: currentUserId,
      wallPos: WallStripPosition(x: 10, y: 12, z: _strips.length + 10),
    );

    setState(() {
      // Đẩy nhẹ các dải ảnh cũ trên tường xuống để dải mới nằm gọn phía trên
      _strips = [
        stripToSave,
        for (final s in _strips)
          s.ownerId == currentUserId && s.wallPos != null
              ? s.copyWith(wallPos: WallStripPosition(x: s.wallPos!.x, y: s.wallPos!.y + 42, z: s.wallPos!.z))
              : s,
      ];
      if (_activeCollab != null) {
        final id = _activeCollab!.id;
        _collabDrafts = _collabDrafts.where((c) => c.id != id).toList();
        _activeCollab = null;
      }
      _draftStrip = null;
      _shootTargetFriendId = null;
    });

    final taggedCount = stripToSave.taggedFriends.length;
    if (stripToSave.visibility == StripVisibility.selected) {
      final recipientCount = stripToSave.recipientIds?.length ?? 1;
      setState(() => _activeTab = AppTab.ribbons);
      _notify(taggedCount > 0
          ? 'Đã gửi riêng cho $recipientCount bạn & gắn thẻ vào tường của họ!'
          : 'Đã gửi riêng dải ảnh lên dây của $recipientCount bạn!');
    } else {
      setState(() {
        _selectedWallUserId = currentUserId;
        _activeTab = AppTab.wall;
      });
      _notify(taggedCount > 0
          ? 'Đã ghim lên tường của bạn & đồng bộ sang tường $taggedCount bạn được thẻ!'
          : 'Đã ghim dải ảnh mới lên tường của bạn!');
    }
  }

  void _handleMoveStripPosition(String stripId, WallStripPosition pos) {
    setState(() {
      _strips = [for (final s in _strips) s.id == stripId ? s.copyWith(wallPos: pos) : s];
    });
  }

  void _handleResetMyWallPositions() {
    var idx = 0;
    setState(() {
      _strips = [
        for (final s in _strips)
          if (s.ownerId == currentUserId || s.taggedFriends.any((t) => t.userId == currentUserId))
            () {
              final col = idx % 2;
              final row = idx ~/ 2;
              idx += 1;
              final isLandscape = s.orientation == StripOrientation.landscape;
              return s.copyWith(
                wallPos: WallStripPosition(
                  x: isLandscape ? (col == 0 ? 10 : 138) : (col == 0 ? 10 : 166),
                  y: row * 245.0 + (col == 1 ? 18 : 8),
                  z: idx,
                ),
              );
            }()
          else
            s,
      ];
    });
    _notify('Đã xếp gọn lại các khung ảnh trên tường!');
  }

  void _handleMoveStripTag(String stripId, String taggedUserId, double x, double y) {
    setState(() {
      _strips = [
        for (final s in _strips)
          s.id != stripId
              ? s
              : s.copyWith(taggedFriends: [
                  for (final t in s.taggedFriends) t.userId == taggedUserId ? t.copyWith(x: x, y: y) : t,
                ]),
      ];
    });
  }

  void _handleToggleReaction(String stripId, ReactionType type) {
    setState(() {
      _strips = [
        for (final strip in _strips)
          if (strip.id != stripId)
            strip
          else if (!strip.reactions.any((r) => r.type == type))
            strip.copyWith(reactions: [...strip.reactions, StripReaction(type: type, count: 1, reactedByMe: true)])
          else
            strip.copyWith(reactions: [
              for (final r in strip.reactions)
                r.type == type
                    ? StripReaction(
                        type: r.type,
                        reactedByMe: !r.reactedByMe,
                        count: r.reactedByMe ? math.max(0, r.count - 1) : r.count + 1,
                      )
                    : r,
            ]),
      ];
    });
  }

  void _handleAddNote(String stripId, String text) {
    final me = _currentUser;
    setState(() {
      _strips = [
        for (final strip in _strips)
          strip.id != stripId
              ? strip
              : strip.copyWith(notes: [
                  StripNote(
                    id: 'note-${DateTime.now().millisecondsSinceEpoch}',
                    authorId: me.id,
                    authorName: me.name,
                    text: text,
                    createdAt: 'Vừa xong',
                  ),
                  ...strip.notes,
                ]),
      ];
    });
  }

  void _handleAddFriend(UserProfile person) {
    if (_users.any((u) => u.id == person.id)) return;
    final starterStrip = PhotoStrip(
      id: 'strip-welcome-${person.id}',
      ownerId: person.id,
      ownerName: person.name,
      ownerUsername: person.username,
      ownerAvatar: person.avatar,
      layout: StripLayoutId.l1x4,
      frame: FrameStyleId.creamPaper,
      filter: FilterPresetId.warmPeach,
      pin: PinHardwareId.washiCream,
      photos: [person.avatar, Img.blueDuo, Img.mintHeart, Img.yellowSilly],
      btsFrames: [person.avatar, Img.blueDuo, Img.yellowSilly],
      caption: 'Chào mừng tới tường ảnh của ${person.name}!',
      captionFont: CaptionFontId.hand,
      dateStamp: '2025.05.14',
      locationStamp: 'SAIGON',
      showDateStamp: true,
      createdAtLabel: 'Hôm nay',
      tiltDeg: -1.4,
      reactions: const [StripReaction(type: ReactionType.heart, count: 4)],
      notes: const [],
    );
    setState(() {
      _users = [..._users, person.copyWith(hasNewStrip: true)];
      _suggestions = _suggestions.where((s) => s.id != person.id).toList();
      _strips = [starterStrip, ..._strips];
    });
    _notify('Đã kết bạn với ${person.name}!');
  }

  void _handleAddByUsername(String rawUsername) {
    final username = rawUsername.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    final displayName = username
        .split(RegExp(r'[._-]'))
        .map((s) => s.isEmpty ? '' : s[0].toUpperCase() + s.substring(1))
        .join(' ');
    _handleAddFriend(UserProfile(
      id: 'u-custom-${DateTime.now().millisecondsSinceEpoch}',
      name: displayName.trim().isEmpty ? username : displayName,
      username: username,
      avatar: Img.lavenderTrio,
      bio: 'Bạn mới kết nối qua QR / Username',
      wallTheme: WallThemeId.plaster,
      isVip: false,
      hasNewStrip: true,
      qrCodeSeed: 'pincut-$username',
    ));
  }

  void _handleVisitWall(String userId) {
    setState(() {
      _selectedWallUserId = userId;
      _activeTab = AppTab.wall;
    });
  }

  void _handleShootForFriend(String friendId) {
    setState(() {
      _activeCollab = null;
      _shootTargetFriendId = friendId;
      _activeTab = AppTab.booth;
    });
  }

  // ---------------- Giao diện ----------------

  @override
  Widget build(BuildContext context) {
    final preset = getAppRetroTheme(_retroTheme);
    return RetroTheme(
      preset: preset,
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        body: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          color: preset.backdrop,
          child: Stack(
            children: [
              const Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(painter: DotPatternPainter(dot: Neo.ink, radius: 1.25, spacing: 16)),
                ),
              ),
              Positioned.fill(child: SafeArea(child: _buildDeviceFrame(context))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDeviceFrame(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final compactLandscape = c.maxWidth > c.maxHeight && c.maxHeight <= 560;
      final isWide = c.maxWidth >= 640 && !compactLandscape;
      final shell = _buildShell(context);

      if (compactLandscape) return shell;

      final radius = isWide ? 32.0 : 26.0;
      return Center(
        child: Padding(
          padding: EdgeInsets.all(isWide ? 16 : 6),
          child: Container(
            width: isWide ? 412 : double.infinity,
            height: isWide ? math.min(860, c.maxHeight * 0.94) : double.infinity,
            decoration: BoxDecoration(
              color: Neo.surface,
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: Neo.ink, width: 2.5),
              boxShadow: Neo.shadow(isWide ? 8 : 5),
            ),
            child: ClipRRect(borderRadius: BorderRadius.circular(radius - 2.5), child: shell),
          ),
        ),
      );
    });
  }

  Widget _buildShell(BuildContext context) {
    final me = _currentUser;
    final friends = _friends;
    final inspected = _inspectedStrip;

    return Container(
      color: Neo.surface,
      child: Stack(
        children: [
          Column(
            children: [
              _Header(
                friendCount: friends.length,
                isVip: me.isVip,
                onBrand: () => setState(() => _activeTab = AppTab.booth),
                onFriends: () => setState(() => _showFriendsModal = true),
                onVip: () => setState(() => _showVipModal = true),
                onSettings: () => setState(() => _showSettingsModal = true),
              ),
              Expanded(
                child: ClipRect(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: KeyedSubtree(key: ValueKey(_activeTab), child: _buildActiveScreen(me, friends)),
                  ),
                ),
              ),
              _BottomDock(
                active: _activeTab,
                onWall: () => setState(() {
                  _selectedWallUserId = me.id;
                  _activeTab = AppTab.wall;
                }),
                onBooth: () => setState(() => _activeTab = AppTab.booth),
                onRibbons: () => setState(() => _activeTab = AppTab.ribbons),
              ),
            ],
          ),

          // Toast nổi
          if (_toastMsg != null)
            Positioned(
              left: 24,
              right: 24,
              top: 64,
              child: IgnorePointer(child: Center(child: NeoToast(key: ValueKey(_toastMsg), message: _toastMsg!))),
            ),

          // Print Studio sau khi chụp
          if (_draftStrip != null)
            Positioned.fill(
              child: PrintStudioModal(
                draftStrip: _draftStrip!,
                friends: friends,
                isVipUser: me.isVip,
                defaultTargetFriendId: _shootTargetFriendId,
                onOpenVip: () => setState(() => _showVipModal = true),
                onDiscard: () => setState(() => _draftStrip = null),
                onPublish: _handlePublishStrip,
              ),
            ),

          // Xem chi tiết dải ảnh
          if (inspected != null)
            Positioned.fill(
              child: StripInspectorModal(
                strip: inspected,
                isVipUser: me.isVip,
                onClose: () => setState(() => _inspectedStripId = null),
                onToggleReaction: _handleToggleReaction,
                onAddNote: _handleAddNote,
                onVisitWall: _handleVisitWall,
              ),
            ),

          if (_showFriendsModal)
            FriendsQrModal(
              currentUser: me,
              friends: friends,
              suggestions: _suggestions,
              onClose: () => setState(() => _showFriendsModal = false),
              onAddFriend: _handleAddFriend,
              onAddByUsername: _handleAddByUsername,
              onVisitWall: _handleVisitWall,
            ),

          if (_showVipModal)
            VipModal(
              isVip: me.isVip,
              onToggleVip: _handleToggleVip,
              onClose: () => setState(() => _showVipModal = false),
            ),

          if (_showSettingsModal)
            SettingsModal(
              currentUser: me,
              retroTheme: _retroTheme,
              onSelectRetroTheme: _handleSelectRetroTheme,
              onChangeWallTheme: _handleChangeMyWallTheme,
              onOpenVip: () => setState(() => _showVipModal = true),
              onClose: () => setState(() => _showSettingsModal = false),
            ),
        ],
      ),
    );
  }

  Widget _buildActiveScreen(UserProfile me, List<UserProfile> friends) {
    switch (_activeTab) {
      case AppTab.booth:
        return BoothCameraView(
          currentUser: me,
          activeCollab: _activeCollab,
          targetFriendName: _targetFriend?.name,
          onClearTargetFriend: () => setState(() => _shootTargetFriendId = null),
          onClearCollab: () => setState(() {
            _activeCollab = null;
            _shootTargetFriendId = null;
          }),
          onOpenVip: () => setState(() => _showVipModal = true),
          onStripCaptured: (draft) => setState(() => _draftStrip = draft),
        );
      case AppTab.wall:
        return WallView(
          currentUser: me,
          friends: friends,
          selectedWallUserId: _selectedWallUserId,
          strips: _strips,
          onSelectWallUser: (id) => setState(() => _selectedWallUserId = id),
          onChangeMyWallTheme: _handleChangeMyWallTheme,
          onMoveStripPosition: _handleMoveStripPosition,
          onResetMyWallPositions: _handleResetMyWallPositions,
          onMoveStripTag: _handleMoveStripTag,
          onInspectStrip: (s) => setState(() => _inspectedStripId = s.id),
          onShootForFriend: _handleShootForFriend,
          onOpenVip: () => setState(() => _showVipModal = true),
          onGoShoot: () => setState(() => _activeTab = AppTab.booth),
        );
      case AppTab.ribbons:
        return FriendsRibbonView(
          currentUser: me,
          friends: friends,
          strips: _strips,
          onInspectStrip: (s) => setState(() => _inspectedStripId = s.id),
          onVisitWall: _handleVisitWall,
          onShootForFriend: _handleShootForFriend,
        );
    }
  }
}

/// Thanh trên cùng tối giản
class _Header extends StatelessWidget {
  final int friendCount;
  final bool isVip;
  final VoidCallback onBrand;
  final VoidCallback onFriends;
  final VoidCallback onVip;
  final VoidCallback onSettings;

  const _Header({
    required this.friendCount,
    required this.isVip,
    required this.onBrand,
    required this.onFriends,
    required this.onVip,
    required this.onSettings,
  });

  @override
  Widget build(BuildContext context) {
    final retro = context.retro;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: const BoxDecoration(
        color: Neo.surface,
        border: Border(bottom: BorderSide(color: Neo.ink, width: 2)),
      ),
      child: Row(
        children: [
          // Logo chữ
          GestureDetector(
            onTap: onBrand,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              NeoBox(
                width: 26,
                height: 26,
                color: retro.accent,
                radius: 8,
                borderWidth: 1.6,
                shadow: 2,
                child: Center(
                  child: Container(width: 8, height: 8, decoration: const BoxDecoration(color: Neo.ink, shape: BoxShape.circle)),
                ),
              ),
              const SizedBox(width: 6),
              Text('PINCUT', style: Neo.display(size: 15, weight: FontWeight.w800, letterSpacing: 0.9)),
            ]),
          ),
          const SizedBox(width: 6),
          // Nút bạn bè & QR ở giữa
          Expanded(
            child: Center(
              child: NeoButton(
                onTap: onFriends,
                color: retro.accent2,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(LucideIcons.users, size: 14, color: Neo.ink),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text('$friendCount bạn bè',
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: Neo.sans(size: 10.5, weight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 6),
                  const Icon(LucideIcons.qrCode, size: 14, color: Neo.ink),
                ]),
              ),
            ),
          ),
          const SizedBox(width: 6),
          // VIP + cài đặt
          NeoButton(
            onTap: onVip,
            color: isVip ? retro.tag : retro.accent,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: IconText(
              icon: LucideIcons.crown,
              iconSize: 12,
              text: isVip ? 'VIP' : 'PLUS',
              style: Neo.mono(size: 9.5),
            ),
          ),
          const SizedBox(width: 6),
          NeoIconButton(icon: LucideIcons.settings, onTap: onSettings, tooltip: 'Cài đặt & khung màu Retro'),
        ],
      ),
    );
  }
}

/// Thanh điều hướng dạng viên thuốc nổi với vệt bút dạ quang
class _BottomDock extends StatelessWidget {
  final AppTab active;
  final VoidCallback onWall;
  final VoidCallback onBooth;
  final VoidCallback onRibbons;

  const _BottomDock({required this.active, required this.onWall, required this.onBooth, required this.onRibbons});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Neo.surface,
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Neo.card,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Neo.ink, width: 2),
          boxShadow: const [BoxShadow(color: Neo.ink, offset: Offset(0, 3))],
        ),
        child: Row(children: [
          _navItem(context, LucideIcons.layoutGrid, 'Tường tôi', active == AppTab.wall, onWall),
          _navItem(context, LucideIcons.camera, 'Chụp', active == AppTab.booth, onBooth),
          _navItem(context, LucideIcons.users, 'Bạn bè', active == AppTab.ribbons, onRibbons),
        ]),
      ),
    );
  }

  Widget _navItem(BuildContext context, IconData icon, String label, bool isActive, VoidCallback onTap) {
    final retro = context.retro;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 40,
          child: Stack(alignment: Alignment.center, children: [
            Positioned.fill(
              left: 8,
              right: 8,
              top: 2,
              bottom: 2,
              child: AnimatedOpacity(
                opacity: isActive ? 1 : 0,
                duration: const Duration(milliseconds: 180),
                child: Transform.rotate(
                  angle: -1.5 * math.pi / 180,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: const Alignment(-1, -0.25),
                        end: const Alignment(1, 0.25),
                        colors: [retro.highlightSoft, retro.highlight, retro.highlight, retro.highlightSoft],
                        stops: const [0, 0.14, 0.86, 1],
                      ),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(999),
                        topRight: Radius.circular(14),
                        bottomRight: Radius.circular(999),
                        bottomLeft: Radius.circular(16),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 18, color: Neo.ink),
              const SizedBox(height: 2),
              Text(label, style: Neo.sans(size: 10.5, weight: FontWeight.w800, height: 1)),
            ]),
          ]),
        ),
      ),
    );
  }
}
