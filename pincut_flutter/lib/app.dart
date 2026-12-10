import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'data/booth_presets.dart';
import 'data/mock_data.dart';
import 'data/pincut_repository.dart';
import 'screens/auth_screen.dart';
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
import 'widgets/photo_image.dart';
import 'widgets/wall_background.dart';

const _retroThemeStorageKey = 'pincut-retro-theme';

class PincutApp extends StatelessWidget {
  /// true: dùng Supabase thật (cần đăng nhập). false: chế độ demo với dữ liệu mẫu (dùng cho test).
  final bool useBackend;

  const PincutApp({super.key, this.useBackend = false});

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
      home: useBackend ? const _AuthGate() : const AppShell(),
    );
  }
}

/// Chuyển giữa màn đăng nhập và app theo trạng thái phiên Supabase
class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final auth = Supabase.instance.client.auth;
    return StreamBuilder<AuthState>(
      stream: auth.onAuthStateChange,
      builder: (context, _) {
        final session = auth.currentSession;
        if (session == null) {
          return RetroTheme(preset: appRetroThemes.first, child: const Scaffold(body: AuthScreen()));
        }
        return AppShell(
          key: ValueKey(session.user.id),
          repository: PincutRepository(Supabase.instance.client),
        );
      },
    );
  }
}

class AppShell extends StatefulWidget {
  /// null = chế độ demo (dữ liệu mẫu trong bộ nhớ)
  final PincutRepository? repository;

  const AppShell({super.key, this.repository});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  PincutRepository? get _repo => widget.repository;
  late final String _meId = _repo?.uid ?? currentUserId;

  AppTab _activeTab = AppTab.booth;
  AppRetroThemeId _retroTheme = AppRetroThemeId.yellow;
  late List<UserProfile> _users = _repo == null ? List.of(initialUsers) : [];
  late List<UserProfile> _suggestions = _repo == null ? List.of(directorySuggestions) : [];
  late List<PhotoStrip> _strips = _repo == null ? List.of(initialStrips) : [];
  late List<CollabDraft> _collabDrafts = _repo == null ? List.of(initialCollabDrafts) : [];

  // Trạng thái tải dữ liệu từ server
  late bool _loading = _repo != null;
  String? _loadError;
  bool _publishing = false;
  DateTime _lastSync = DateTime.fromMillisecondsSinceEpoch(0);
  final Map<String, WallStripPosition> _pendingPositions = {};
  final Map<String, Timer> _saveTimers = {};

  // Trạng thái điều hướng phụ
  late String _selectedWallUserId = _meId;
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
    if (_repo != null) _syncFromServer();
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    for (final t in _saveTimers.values) {
      t.cancel();
    }
    super.dispose();
  }

  /// Tải hồ sơ, bạn bè, gợi ý và dải ảnh từ Supabase
  Future<void> _syncFromServer({bool quiet = false}) async {
    final repo = _repo;
    if (repo == null) return;
    if (!quiet) setState(() => _loadError = null);
    try {
      final me = await repo.loadMe();
      final friends = await repo.loadFriends();
      final suggestions = await repo.loadSuggestions({for (final f in friends) f.id});
      final strips = await repo.loadStrips();
      if (!mounted) return;
      setState(() {
        _users = [me, ...friends];
        _suggestions = suggestions;
        // Giữ vị trí đang kéo dở (chưa kịp lưu) để dải ảnh không nhảy
        _strips = [for (final s in strips) _pendingPositions.containsKey(s.id) ? s.copyWith(wallPos: _pendingPositions[s.id]) : s];
        _loading = false;
        _lastSync = DateTime.now();
      });
    } catch (e) {
      if (!mounted) return;
      if (_loading) {
        setState(() => _loadError = friendlyError(e));
      } else if (!quiet) {
        _notify(friendlyError(e));
      }
    }
  }

  void _maybeResync() {
    if (_repo != null && DateTime.now().difference(_lastSync) > const Duration(seconds: 20)) {
      _syncFromServer(quiet: true);
    }
  }

  /// Gọi server; nếu lỗi thì báo và đồng bộ lại để giao diện khớp dữ liệu thật
  Future<void> _remote(Future<void> Function(PincutRepository repo) action) async {
    final repo = _repo;
    if (repo == null) return;
    try {
      await action(repo);
    } catch (e) {
      _notify(friendlyError(e));
      _syncFromServer(quiet: true);
    }
  }

  /// Lưu vị trí kéo thả sau khi người dùng dừng tay 600ms
  void _scheduleSave(String key, Future<void> Function(PincutRepository repo) action) {
    if (_repo == null) return;
    _saveTimers[key]?.cancel();
    _saveTimers[key] = Timer(const Duration(milliseconds: 600), () {
      _saveTimers.remove(key);
      _remote(action);
    });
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

  UserProfile get _currentUser => _users.firstWhere((u) => u.id == _meId, orElse: () => _users.first);
  List<UserProfile> get _friends => _users.where((u) => u.id != _meId).toList();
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
    if (_repo != null) {
      // Quyền VIP do server quản lý; chưa có cổng thanh toán nên chưa tự bật được
      _notify('Thanh toán PINCUT+ đang hoàn thiện — sắp mở bán!');
      return;
    }
    final wasVip = _currentUser.isVip;
    setState(() {
      _users = [for (final u in _users) u.id == _meId ? u.copyWith(isVip: !u.isVip) : u];
    });
    _notify(wasVip ? 'Đã chuyển về bản Thường' : 'Đã mở khóa PINCUT+ VIP (Demo)!');
  }

  void _handleChangeMyWallTheme(WallThemeId theme) {
    setState(() {
      _users = [for (final u in _users) u.id == _meId ? u.copyWith(wallTheme: theme) : u];
    });
    _remote((r) => r.updateWallTheme(theme));
  }

  void _handleSelectRetroTheme(AppRetroThemeId id) {
    setState(() => _retroTheme = id);
    _saveRetroTheme(id);
    _notify('Đã đổi khung màu ${getAppRetroTheme(id).label}!');
  }

  Future<void> _handlePublishStrip(PhotoStrip finalStrip) async {
    final stripToSave = finalStrip.copyWith(
      ownerId: _meId,
      wallPos: WallStripPosition(x: 10, y: 12, z: _strips.length + 10),
    );

    // Bản thật: tải ảnh lên & ghi vào Supabase trước, lỗi thì giữ nguyên Print Studio để thử lại
    final repo = _repo;
    if (repo != null) {
      if (_publishing) return;
      setState(() => _publishing = true);
      _notify('Đang tải dải ảnh lên...');
      try {
        // Đẩy các dải cũ trên tường xuống để dải mới nằm gọn phía trên
        final shifted = {
          for (final s in _strips)
            if (s.ownerId == _meId && s.wallPos != null)
              s.id: WallStripPosition(x: s.wallPos!.x, y: s.wallPos!.y + 42, z: s.wallPos!.z),
        };
        await repo.publishStrip(stripToSave);
        await repo.saveWallPositions(shifted);
        await _syncFromServer(quiet: true);
      } catch (e) {
        if (mounted) {
          setState(() => _publishing = false);
          _notify(friendlyError(e));
        }
        return;
      }
      if (!mounted) return;
      setState(() {
        _publishing = false;
        _draftStrip = null;
        _shootTargetFriendId = null;
        _activeCollab = null;
      });
      _afterPublishNavigate(stripToSave);
      return;
    }

    setState(() {
      // Đẩy nhẹ các dải ảnh cũ trên tường xuống để dải mới nằm gọn phía trên
      _strips = [
        stripToSave,
        for (final s in _strips)
          s.ownerId == _meId && s.wallPos != null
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
    _afterPublishNavigate(stripToSave);
  }

  void _afterPublishNavigate(PhotoStrip stripToSave) {
    final taggedCount = stripToSave.taggedFriends.length;
    if (stripToSave.visibility == StripVisibility.selected) {
      final recipientCount = stripToSave.recipientIds?.length ?? 1;
      setState(() => _activeTab = AppTab.ribbons);
      _notify(taggedCount > 0
          ? 'Đã gửi riêng cho $recipientCount bạn & gắn thẻ vào tường của họ!'
          : 'Đã gửi riêng dải ảnh lên dây của $recipientCount bạn!');
    } else {
      setState(() {
        _selectedWallUserId = _meId;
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
    _pendingPositions[stripId] = pos;
    _scheduleSave('pos:$stripId', (r) async {
      final p = _pendingPositions.remove(stripId);
      if (p != null) await r.saveWallPositions({stripId: p});
    });
  }

  void _handleResetMyWallPositions() {
    var idx = 0;
    final saved = <String, WallStripPosition>{};
    setState(() {
      _strips = [
        for (final s in _strips)
          if (s.ownerId == _meId || s.taggedFriends.any((t) => t.userId == _meId))
            () {
              final col = idx % 2;
              final row = idx ~/ 2;
              idx += 1;
              final isLandscape = s.orientation == StripOrientation.landscape;
              final pos = WallStripPosition(
                x: isLandscape ? (col == 0 ? 10 : 138) : (col == 0 ? 10 : 166),
                y: row * 245.0 + (col == 1 ? 18 : 8),
                z: idx,
              );
              saved[s.id] = pos;
              return s.copyWith(wallPos: pos);
            }()
          else
            s,
      ];
    });
    _notify('Đã xếp gọn lại các khung ảnh trên tường!');
    _remote((r) => r.saveWallPositions(saved));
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
    _scheduleSave('tag:$stripId:$taggedUserId', (r) => r.updateTag(stripId, taggedUserId, x, y));
  }

  void _handleToggleReaction(String stripId, ReactionType type) {
    final strip = _strips.where((s) => s.id == stripId).firstOrNull;
    final wasOn = strip?.reactions.any((r) => r.type == type && r.reactedByMe) ?? false;
    _remote((r) => r.setReaction(stripId, type, !wasOn));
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
    _remote((r) => r.addNote(stripId, text, me.name));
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

  /// Kết bạn thật qua hàm add_friend trên server rồi tải lại dữ liệu
  Future<void> _addFriendRemote(String username) async {
    final repo = _repo!;
    try {
      final friend = await repo.addFriendByUsername(username);
      await _syncFromServer(quiet: true);
      _notify('Đã kết bạn với ${friend.name}!');
    } catch (e) {
      _notify(friendlyError(e));
    }
  }

  void _handleAddFriend(UserProfile person) {
    if (_users.any((u) => u.id == person.id)) return;
    if (_repo != null) {
      _addFriendRemote(person.username);
      return;
    }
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
    if (_repo != null) {
      _addFriendRemote(username);
      return;
    }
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

  /// Đổi ảnh đại diện: chọn ảnh trong máy → tải lên Supabase (bản demo chỉ đổi trong bộ nhớ)
  Future<void> _handleChangeAvatar() async {
    final XFile? file;
    try {
      file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, maxHeight: 1600);
    } catch (_) {
      _notify('Không mở được thư viện ảnh.');
      return;
    }
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final repo = _repo;
    if (repo == null) {
      final key = PhotoStore.put(bytes);
      setState(() {
        _users = [for (final u in _users) u.id == _meId ? u.copyWith(avatar: key) : u];
      });
      _notify('Đã đổi ảnh đại diện!');
      return;
    }
    _notify('Đang tải ảnh đại diện lên...');
    try {
      await repo.updateAvatar(bytes);
      await _syncFromServer(quiet: true);
      _notify('Đã đổi ảnh đại diện!');
    } catch (e) {
      _notify(friendlyError(e));
    }
  }

  /// Xoá vĩnh viễn tài khoản (đã xác nhận ở hộp thoại trong Cài đặt)
  Future<void> _handleDeleteAccount() async {
    final repo = _repo;
    if (repo == null) return;
    setState(() => _showSettingsModal = false);
    _notify('Đang xoá tài khoản...');
    try {
      await repo.deleteAccount(); // xong sẽ tự quay về màn đăng nhập
    } catch (e) {
      _notify(friendlyError(e));
    }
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
    if (_loading || _users.isEmpty) return _buildLoading();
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
                onWall: () {
                  setState(() {
                    _selectedWallUserId = me.id;
                    _activeTab = AppTab.wall;
                  });
                  _maybeResync();
                },
                onBooth: () => setState(() => _activeTab = AppTab.booth),
                onRibbons: () {
                  setState(() => _activeTab = AppTab.ribbons);
                  _maybeResync();
                },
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
              onSignOut: _repo == null ? null : () => _repo!.signOut(),
              onChangeAvatar: _handleChangeAvatar,
              onDeleteAccount: _repo == null ? null : _handleDeleteAccount,
            ),
        ],
      ),
    );
  }

  /// Màn chờ khi đang tải dữ liệu lần đầu (hoặc báo lỗi kèm nút thử lại)
  Widget _buildLoading() {
    final retro = getAppRetroTheme(_retroTheme);
    return WallSurface(
      theme: WallThemeId.plaster,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: NeoBox(
            radius: 20,
            padding: const EdgeInsets.all(20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('PINCUT', style: Neo.display(size: 22, letterSpacing: 1.3)),
              const SizedBox(height: 14),
              if (_loadError == null) ...[
                const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 3, color: Neo.ink)),
                const SizedBox(height: 12),
                Text('Đang mở tường ảnh của bạn...', style: Neo.sans(size: 12, weight: FontWeight.w700)),
              ] else ...[
                Text(_loadError!, textAlign: TextAlign.center, style: Neo.sans(size: 12, weight: FontWeight.w700)),
                const SizedBox(height: 14),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  NeoButton.big(
                    onTap: () {
                      setState(() => _loadError = null);
                      _syncFromServer();
                    },
                    color: retro.accent,
                    child: IconText(icon: LucideIcons.refreshCw, text: 'Thử lại', style: Neo.sans(size: 12, weight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 8),
                  NeoButton.big(
                    onTap: () => _repo?.signOut(),
                    child: IconText(icon: LucideIcons.logOut, text: 'Đăng xuất', style: Neo.sans(size: 12, weight: FontWeight.w800)),
                  ),
                ]),
              ],
            ]),
          ),
        ),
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
