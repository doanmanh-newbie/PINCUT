import 'dart:async';
import 'dart:math' as math;

import 'package:camera/camera.dart' hide FlashMode;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/booth_presets.dart';
import '../models/booth.dart';
import '../theme/neo.dart';
import '../widgets/neo_widgets.dart';
import '../widgets/photo_image.dart';
import '../widgets/photo_strip_card.dart' show PulseDot;

const List<int> _timerOptions = [3, 5, 7, 0];

/// Buồng chụp photobooth (chuyển từ BoothCameraView.tsx)
class BoothCameraView extends StatefulWidget {
  final UserProfile currentUser;
  final CollabDraft? activeCollab;
  final String? targetFriendName;
  final VoidCallback onClearTargetFriend;
  final VoidCallback onClearCollab;
  final VoidCallback onOpenVip;
  final ValueChanged<PhotoStrip> onStripCaptured;

  const BoothCameraView({
    super.key,
    required this.currentUser,
    required this.activeCollab,
    required this.targetFriendName,
    required this.onClearTargetFriend,
    required this.onClearCollab,
    required this.onOpenVip,
    required this.onStripCaptured,
  });

  @override
  State<BoothCameraView> createState() => _BoothCameraViewState();
}

class _BoothCameraViewState extends State<BoothCameraView> {
  CaptureMode _captureMode = CaptureMode.strip;
  StripLayoutId _layoutId = StripLayoutId.l1x4;
  StripOrientation _orientation = StripOrientation.portrait;
  bool _isDeviceLandscape = false;
  FilterPresetId _filterId = FilterPresetId.studio;
  int _timerSec = 3;
  FlashMode _flashMode = FlashMode.ring;
  bool _recordBts = true;
  final _captionCtrl = TextEditingController();
  bool _showCaptionInput = false;

  int _promptIdx = 0;
  int _backdropIdx = 0;
  bool _useLiveCamera = false;
  String? _cameraError;
  bool _isMirrored = true;
  CameraController? _camera;

  bool _isShooting = false;
  int? _countdown;
  bool _flashActive = false;
  List<String> _capturedPhotos = [];
  List<String> _btsFrames = [];
  bool _isRecordingVideo = false;
  int _videoSeconds = 0;
  Timer? _videoTimer;
  bool _aborted = false;

  String get _quickCaption => _captionCtrl.text;
  LayoutPreset get _activeLayout => getEffectiveLayout(widget.activeCollab != null ? StripLayoutId.l1x4 : _layoutId, _orientation);
  FilterPreset get _activeFilter => getFilterPreset(_filterId);
  int get _totalNeededShots => widget.activeCollab != null ? 2 : _activeLayout.shotCount;
  StudioBackdrop get _currentBackdrop => virtualStudioBackdrops[_backdropIdx % virtualStudioBackdrops.length];
  bool get _isLandscape => _orientation == StripOrientation.landscape;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Tự chuyển sang chụp ngang khi xoay điện thoại
    final size = MediaQuery.sizeOf(context);
    final deviceLandscape = size.width > size.height && size.height <= 560;
    if (deviceLandscape != _isDeviceLandscape) {
      _isDeviceLandscape = deviceLandscape;
      if (deviceLandscape) _orientation = StripOrientation.landscape;
    }
  }

  @override
  void dispose() {
    _aborted = true;
    _videoTimer?.cancel();
    _camera?.dispose();
    _captionCtrl.dispose();
    super.dispose();
  }

  // ---------------- Camera ----------------

  Future<void> _stopLiveStream() async {
    final cam = _camera;
    _camera = null;
    if (mounted) setState(() => _useLiveCamera = false);
    await cam?.dispose();
  }

  Future<void> _toggleLiveCamera() async {
    if (_useLiveCamera) {
      await _stopLiveStream();
      return;
    }
    setState(() => _cameraError = null);
    try {
      final cams = await availableCameras();
      if (cams.isEmpty) throw Exception('Thiết bị không có camera.');
      final front = cams.firstWhere((c) => c.lensDirection == CameraLensDirection.front, orElse: () => cams.first);
      final ctrl = CameraController(front, ResolutionPreset.high, enableAudio: false);
      await ctrl.initialize();
      if (!mounted) {
        await ctrl.dispose();
        return;
      }
      setState(() {
        _camera = ctrl;
        _useLiveCamera = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _cameraError = 'Không truy cập được camera — đang dùng chế độ Studio Ảo để bạn trải nghiệm.');
      Timer(const Duration(milliseconds: 3500), () {
        if (mounted) setState(() => _cameraError = null);
      });
    }
  }

  Future<String> _captureSingleFrame(int shotIndex) async {
    final cam = _camera;
    if (_useLiveCamera && cam != null && cam.value.isInitialized && !cam.value.isTakingPicture) {
      try {
        final file = await cam.takePicture();
        return PhotoStore.put(await file.readAsBytes());
      } catch (_) {
        // rơi về Studio Ảo
      }
    }
    // Studio Ảo đổi tư thế tự nhiên qua từng khung
    return virtualStudioBackdrops[(_backdropIdx + shotIndex) % virtualStudioBackdrops.length].photo;
  }

  String _todayStamp() {
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${now.year}.${two(now.month)}.${two(now.day)}';
  }

  void _finishSession(List<String> shots, List<String> bts, {bool isVideoClip = false}) {
    final collab = widget.activeCollab;
    final me = widget.currentUser;
    final finalPhotos = collab != null ? [...collab.firstHalfPhotos, ...shots.take(2)] : shots;
    final caption = _quickCaption.trim().isNotEmpty
        ? _quickCaption.trim()
        : collab != null
            ? 'Chụp ghép 2+2 cùng ${collab.starterName}'
            : isVideoClip
                ? 'Khoảnh khắc Video Booth hôm nay'
                : '';

    final draft = PhotoStrip(
      id: 'strip-${DateTime.now().millisecondsSinceEpoch}',
      ownerId: me.id,
      ownerName: me.name,
      ownerUsername: me.username,
      ownerAvatar: me.avatar,
      layout: collab != null ? StripLayoutId.l1x4 : (isVideoClip ? StripLayoutId.l1x2 : _layoutId),
      orientation: _orientation,
      frame: collab?.frame ?? FrameStyleId.matteWhite,
      filter: _filterId,
      pin: PinHardwareId.washiCoral,
      photos: finalPhotos,
      btsFrames: bts.isNotEmpty ? bts : finalPhotos,
      isVideoClip: isVideoClip,
      caption: caption,
      captionFont: CaptionFontId.hand,
      dateStamp: _todayStamp(),
      locationStamp: 'SAIGON',
      showDateStamp: true,
      createdAtLabel: 'Vừa xong',
      tiltDeg: double.parse(((math.Random().nextDouble() - 0.5) * 4).toStringAsFixed(1)),
      reactions: const [],
      notes: const [],
      isCollab: collab != null,
      collabPartnerName: collab?.starterName,
      isVipExport: me.isVip,
    );

    setState(() {
      _capturedPhotos = [];
      _btsFrames = [];
      _isShooting = false;
      _countdown = null;
    });
    widget.onStripCaptured(draft);
  }

  void _triggerShutterFlash() {
    if (_flashMode == FlashMode.off) return;
    setState(() => _flashActive = true);
    Timer(const Duration(milliseconds: 320), () {
      if (mounted) setState(() => _flashActive = false);
    });
  }

  Future<void> _runAutoStripSession() async {
    if (_isShooting) return;
    _aborted = false;
    setState(() {
      _isShooting = true;
      _capturedPhotos = [];
      _btsFrames = [];
      _showCaptionInput = false;
    });

    final shots = <String>[];
    final bts = <String>[];
    final total = _totalNeededShots;

    for (var i = 0; i < total; i++) {
      // Đếm ngược trước mỗi khung (0s = chụp nhanh 1s)
      final waitSecs = _timerSec == 0 ? 1 : _timerSec;
      for (var s = waitSecs; s >= 1; s--) {
        if (_aborted || !mounted) return;
        setState(() => _countdown = s);
        final tick = Future.delayed(Duration(milliseconds: _timerSec == 0 ? 380 : 820));
        if (_recordBts) bts.add(await _captureSingleFrame(i + s));
        await tick;
      }
      if (_aborted || !mounted) return;
      setState(() => _countdown = null);
      _triggerShutterFlash();

      final photo = await _captureSingleFrame(i);
      shots.add(photo);
      bts.add(photo);
      if (!mounted) return;
      setState(() {
        _capturedPhotos = List.of(shots);
        _btsFrames = List.of(bts);
        if (!_useLiveCamera) _backdropIdx = (_backdropIdx + 1) % virtualStudioBackdrops.length;
      });

      if (i < total - 1) await Future.delayed(const Duration(milliseconds: 420));
    }
    if (!mounted || _aborted) return;
    _finishSession(shots, bts);
  }

  // Chế độ quay Video Booth trực tiếp
  Future<void> _toggleVideoRecording() async {
    if (_isRecordingVideo) {
      _videoTimer?.cancel();
      setState(() => _isRecordingVideo = false);
      final captured = [await _captureSingleFrame(0), await _captureSingleFrame(1)];
      final bts = _btsFrames.length >= 2
          ? [..._btsFrames, ...captured]
          : virtualStudioBackdrops.take(4).map((b) => b.photo).toList();
      if (mounted) _finishSession(captured, bts, isVideoClip: true);
      return;
    }

    setState(() {
      _videoSeconds = 0;
      _btsFrames = [];
      _isRecordingVideo = true;
      _showCaptionInput = false;
    });

    _videoTimer = Timer.periodic(const Duration(milliseconds: 950), (_) async {
      if (!mounted || !_isRecordingVideo) return;
      final next = _videoSeconds + 1;
      if (next >= 8) {
        // Tự kết thúc sau 8 giây
        _videoTimer?.cancel();
        setState(() {
          _isRecordingVideo = false;
          _videoSeconds = 0;
        });
        final captured = [await _captureSingleFrame(0), await _captureSingleFrame(2)];
        final bts = _btsFrames.length >= 2 ? _btsFrames : virtualStudioBackdrops.take(5).map((b) => b.photo).toList();
        if (mounted) _finishSession(captured, bts, isVideoClip: true);
        return;
      }
      final frame = await _captureSingleFrame(_btsFrames.length);
      if (!mounted || !_isRecordingVideo) return;
      setState(() {
        _videoSeconds = next;
        _btsFrames = [..._btsFrames, frame];
        if (!_useLiveCamera) _backdropIdx = (_backdropIdx + 1) % virtualStudioBackdrops.length;
      });
    });
  }

  Future<void> _handleUploadPhotos() async {
    try {
      final files = await ImagePicker().pickMultiImage();
      if (files.isEmpty) return;
      final keys = <String>[];
      for (final f in files) {
        keys.add(PhotoStore.put(await f.readAsBytes()));
      }
      final padded = [for (var i = 0; i < _totalNeededShots; i++) keys[i % keys.length]];
      if (mounted) _finishSession(padded, padded);
    } catch (_) {}
  }

  void _cycleTimer() {
    final idx = _timerOptions.indexOf(_timerSec);
    setState(() => _timerSec = _timerOptions[(idx + 1) % _timerOptions.length]);
  }

  void _cycleFlash() {
    setState(() {
      _flashMode = switch (_flashMode) {
        FlashMode.off => FlashMode.ring,
        FlashMode.ring => FlashMode.burst,
        FlashMode.burst => FlashMode.off,
      };
    });
  }

  void _toggleOrientation() {
    if (_isShooting || _isRecordingVideo) return;
    setState(() => _orientation = _isLandscape ? StripOrientation.portrait : StripOrientation.landscape);
  }

  // ---------------- Giao diện ----------------

  @override
  Widget build(BuildContext context) {
    final collab = widget.activeCollab;
    final children = <Widget>[
      if (!_isDeviceLandscape && (collab != null || widget.targetFriendName != null)) _buildContextBanner(collab),
      Expanded(child: _buildViewfinder()),
      _isDeviceLandscape ? SizedBox(width: 168, child: _buildControls()) : _buildControls(),
    ];
    return Container(
      color: Neo.surface,
      child: _isDeviceLandscape
          ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: children)
          : Column(children: children),
    );
  }

  Widget _buildContextBanner(CollabDraft? collab) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: NeoBox(
        color: context.retro.tag,
        radius: 12,
        borderWidth: 1.6,
        shadow: 2,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(children: [
          const Icon(LucideIcons.users, size: 14, color: Neo.ink),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              collab != null
                  ? 'Chụp ghép 2+2 với ${collab.starterName} (chụp 2 khung cuối)'
                  : 'Chụp nối vào dây ảnh của ${widget.targetFriendName}',
              overflow: TextOverflow.ellipsis,
              style: Neo.sans(size: 12, weight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            label: 'Bỏ người nhận',
            button: true,
            child: GestureDetector(
              onTap: collab != null ? widget.onClearCollab : widget.onClearTargetFriend,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: Neo.ink, width: 1),
                ),
                child: const Icon(LucideIcons.x, size: 14, color: Neo.ink),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildStage() {
    final filter = _activeFilter.colorFilter;
    final cam = _camera;
    Widget preview;
    if (_useLiveCamera && cam != null && cam.value.isInitialized) {
      final ps = cam.value.previewSize;
      preview = ClipRect(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: ps?.height ?? 300,
            height: ps?.width ?? 400,
            child: ColorFiltered(
              colorFilter: filter,
              child: Transform.flip(flipX: _isMirrored, child: CameraPreview(cam)),
            ),
          ),
        ),
      );
    } else {
      preview = Stack(fit: StackFit.expand, children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          layoutBuilder: (current, previous) => Stack(fit: StackFit.expand, children: [...previous, ?current]),
          child: SizedBox.expand(
            key: ValueKey(_currentBackdrop.id),
            child: PhotoImage(_currentBackdrop.photo, fit: BoxFit.cover, filter: filter),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x59000000), Colors.transparent, Color(0x8C000000)],
            ),
          ),
        ),
      ]);
    }

    final cropLandscape = _isLandscape && !_isDeviceLandscape;
    final radius = cropLandscape ? 20.0 : 0.0;

    Widget stage = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        color: const Color(0xFF18181B),
        child: Stack(fit: StackFit.expand, children: [
          preview,
          // Lưới bố cục 3x3
          IgnorePointer(
            child: Opacity(
              opacity: 0.2,
              child: Column(children: [
                for (var r = 0; r < 3; r++)
                  Expanded(
                    child: Row(children: [
                      for (var c = 0; c < 3; c++)
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 0.5)),
                          ),
                        ),
                    ]),
                  ),
              ]),
            ),
          ),
          // Vòng sáng softbox
          if (_flashMode == FlashMode.ring)
            IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(cropLandscape ? 20 : 24),
                  border: Border.all(color: const Color(0xD9FFF5DF), width: 6),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(cropLandscape ? 14 : 18),
                    gradient: const RadialGradient(
                      radius: 0.9,
                      colors: [Colors.transparent, Colors.transparent, Color(0x55FFF5DF)],
                      stops: [0, 0.7, 1],
                    ),
                  ),
                ),
              ),
            ),
          if (_isLandscape && !_isShooting && !_isRecordingVideo)
            Positioned(
              left: 10,
              bottom: 10,
              child: IgnorePointer(
                child: NeoBox(
                  color: context.retro.accent2,
                  radius: 999,
                  borderWidth: 1.6,
                  shadow: 2,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  child: IconText(
                    icon: LucideIcons.rectangleHorizontal,
                    iconSize: 12,
                    text: 'NGANG 4:3 · ${_activeLayout.shortLabel}',
                    style: Neo.mono(size: 9, letterSpacing: 0.5),
                  ),
                ),
              ),
            ),
        ]),
      ),
    );

    if (cropLandscape) {
      stage = Center(child: AspectRatio(aspectRatio: 4 / 3, child: stage));
    }
    return AnimatedSwitcher(duration: const Duration(milliseconds: 300), child: KeyedSubtree(key: ValueKey(cropLandscape), child: stage));
  }

  Widget _buildViewfinder() {
    final retro = context.retro;
    final busy = _isShooting || _isRecordingVideo;
    final total = _totalNeededShots;

    return Container(
      margin: _isDeviceLandscape ? const EdgeInsets.fromLTRB(8, 8, 0, 8) : const EdgeInsets.fromLTRB(12, 8, 12, 0),
      decoration: BoxDecoration(
        color: const Color(0xFF18181B),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Neo.ink, width: 2),
        boxShadow: Neo.shadow(4),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: LayoutBuilder(builder: (context, c) {
          final showFlashLabel = c.maxWidth >= 360;
          final showCamLabel = c.maxWidth >= 335;
          return Stack(children: [
            Positioned.fill(child: _buildStage()),

            // Điều khiển nổi phía trên
            Positioned(
              left: 10,
              right: 10,
              top: 12,
              child: Row(children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    child: Row(children: [
                      NeoButton(
                        onTap: busy ? null : _cycleTimer,
                        color: Neo.card,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        child: IconText(
                          icon: LucideIcons.timer,
                          text: _timerSec == 0 ? 'Nhanh' : '${_timerSec}s',
                          style: Neo.sans(size: 10.5, weight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(width: 6),
                      NeoButton(
                        onTap: busy ? null : _toggleOrientation,
                        color: _isLandscape ? retro.accent : Neo.card,
                        tooltip: 'Chuyển chụp Dọc / Ngang',
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        child: IconText(
                          icon: _isLandscape ? LucideIcons.rectangleHorizontal : LucideIcons.rectangleVertical,
                          text: _isLandscape ? 'Ngang' : 'Dọc',
                          style: Neo.sans(size: 10.5, weight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(width: 6),
                      NeoButton(
                        onTap: _cycleFlash,
                        color: _flashMode == FlashMode.off ? Colors.white : retro.accent,
                        tooltip: 'Chế độ đèn Flash / Vòng sáng',
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(
                            _flashMode == FlashMode.off ? LucideIcons.zapOff : LucideIcons.zap,
                            size: 14,
                            color: _flashMode == FlashMode.off ? Neo.zinc600 : Neo.ink,
                          ),
                          if (showFlashLabel) ...[
                            const SizedBox(width: 4),
                            Text(
                              switch (_flashMode) { FlashMode.off => 'Tắt', FlashMode.ring => 'Sáng', FlashMode.burst => 'Flash' },
                              style: Neo.sans(size: 10.5, weight: FontWeight.w800, color: _flashMode == FlashMode.off ? Neo.zinc600 : Neo.ink),
                            ),
                          ],
                        ]),
                      ),
                      if (_captureMode == CaptureMode.strip) ...[
                        const SizedBox(width: 6),
                        NeoButton(
                          onTap: () => setState(() => _recordBts = !_recordBts),
                          color: _recordBts ? Neo.coral : Colors.white,
                          tooltip: 'Tự động quay video hậu trường trong lúc chụp',
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            _recordBts
                                ? const PulseDot(size: 6)
                                : Container(width: 6, height: 6, decoration: const BoxDecoration(color: Neo.zinc500, shape: BoxShape.circle)),
                            const SizedBox(width: 4),
                            Text('BTS', style: Neo.sans(size: 10.5, weight: FontWeight.w800, color: _recordBts ? Neo.ink : Neo.zinc600)),
                          ]),
                        ),
                      ],
                    ]),
                  ),
                ),
                const SizedBox(width: 6),
                if (_useLiveCamera) ...[
                  NeoIconButton(
                    icon: LucideIcons.refreshCw,
                    size: 30,
                    color: Neo.card,
                    tooltip: 'Lật gương camera',
                    onTap: () => setState(() => _isMirrored = !_isMirrored),
                  ),
                  const SizedBox(width: 6),
                ],
                NeoButton(
                  onTap: _toggleLiveCamera,
                  color: _useLiveCamera ? retro.tag : retro.accent2,
                  tooltip: 'Camera thật',
                  height: 30,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(LucideIcons.camera, size: 14, color: Neo.ink),
                    if (showCamLabel) ...[
                      const SizedBox(width: 4),
                      Text(_useLiveCamera ? 'Cam thật' : 'Bật Cam', style: Neo.sans(size: 10.5, weight: FontWeight.w800)),
                    ],
                  ]),
                ),
              ]),
            ),

            // Gợi ý tạo dáng mỗi ngày
            if (!busy && !_isLandscape)
              Positioned(
                left: 12,
                right: 12,
                top: 52,
                child: NeoButton(
                  onTap: () => setState(() => _promptIdx = (_promptIdx + 1) % dailyPrompts.length),
                  color: Neo.card,
                  radius: 12,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Row(children: [
                    const Icon(LucideIcons.sparkles, size: 14, color: Neo.ink),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(dailyPrompts[_promptIdx],
                          overflow: TextOverflow.ellipsis, style: Neo.sans(size: 10.5, weight: FontWeight.w700)),
                    ),
                    const SizedBox(width: 8),
                    NeoPill(
                      color: retro.tag,
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      child: Text('ĐỔI', style: Neo.mono(size: 8.5, weight: FontWeight.w700)),
                    ),
                  ]),
                ),
              ),

            // Tiến độ khung + REC
            if (busy)
              Positioned(
                left: 0,
                right: 0,
                top: 56,
                child: Column(children: [
                  NeoBox(
                    color: Neo.coral,
                    radius: 999,
                    borderWidth: 1.6,
                    shadow: 2,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const PulseDot(size: 8),
                      const SizedBox(width: 8),
                      Text(
                        _isRecordingVideo
                            ? 'REC VIDEO 00:0$_videoSeconds'
                            : 'KHUNG ${math.min(_capturedPhotos.length + 1, total)}/$total${_recordBts ? ' · REC BTS' : ''}',
                        style: Neo.mono(size: 12),
                      ),
                    ]),
                  ),
                  if (_isShooting) ...[
                    const SizedBox(height: 8),
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      for (var i = 0; i < total; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: i <= _capturedPhotos.length ? 20 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(99),
                            color: i < _capturedPhotos.length
                                ? Neo.red
                                : i == _capturedPhotos.length
                                    ? Colors.white
                                    : Colors.white.withValues(alpha: 0.35),
                          ),
                        ),
                    ]),
                  ],
                ]),
              ),

            // Số đếm ngược lớn
            if (_countdown != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: Center(
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey(_countdown),
                      tween: Tween(begin: 1.35, end: 1),
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutBack,
                      builder: (context, s, child) => Transform.scale(scale: s, child: child),
                      child: Text(
                        '$_countdown',
                        style: Neo.display(size: 92, weight: FontWeight.w800, color: Colors.white).copyWith(
                          shadows: const [Shadow(color: Neo.ink, offset: Offset(4, 4))],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            // Ô nhập chữ nhanh
            if (_showCaptionInput && !_isShooting)
              Positioned(
                left: 12,
                right: 12,
                bottom: 56,
                child: NeoBox(
                  radius: 12,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Row(children: [
                    Expanded(
                      child: NeoTextField(
                        controller: _captionCtrl,
                        hint: 'Nhập chữ in lên dải ảnh...',
                        maxLength: 46,
                        autofocus: true,
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => setState(() => _showCaptionInput = false),
                        style: Neo.sans(size: 12, weight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 8),
                    NeoButton(
                      onTap: () => setState(() => _showCaptionInput = false),
                      color: retro.accent,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      child: Text('Xong', style: Neo.sans(size: 10, weight: FontWeight.w900)),
                    ),
                  ]),
                ),
              ),

            // Nút thêm chữ
            if (!busy)
              Positioned(
                right: 12,
                bottom: 12,
                child: NeoButton(
                  onTap: () => setState(() => _showCaptionInput = !_showCaptionInput),
                  color: _quickCaption.isNotEmpty || _showCaptionInput ? retro.tag : Neo.card,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: IconText(
                    icon: LucideIcons.messageSquareText,
                    text: _quickCaption.isNotEmpty ? 'Đã nhập chữ' : 'Thêm chữ',
                    style: Neo.sans(size: 10.5, weight: FontWeight.w800),
                  ),
                ),
              ),

            // Ảnh vừa chụp thu nhỏ
            if (_capturedPhotos.isNotEmpty)
              Positioned(
                left: 12,
                bottom: 12,
                child: Row(children: [
                  for (var i = 0; i < _capturedPhotos.length; i++)
                    TweenAnimationBuilder<double>(
                      key: ValueKey('thumb-$i'),
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutBack,
                      builder: (context, t, child) => Transform.scale(scale: t, child: child),
                      child: Container(
                        margin: const EdgeInsets.only(right: 6),
                        width: 36,
                        height: 48,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 6, offset: Offset(0, 2))],
                        ),
                        child: ClipRRect(borderRadius: BorderRadius.circular(4), child: PhotoImage(_capturedPhotos[i])),
                      ),
                    ),
                ]),
              ),

            // Thông báo lỗi camera
            if (_cameraError != null)
              Positioned(
                left: 16,
                right: 16,
                bottom: 64,
                child: NeoBox(
                  color: const Color(0xFFFFE135),
                  radius: 12,
                  borderWidth: 1.6,
                  shadow: 2,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Text(_cameraError!, textAlign: TextAlign.center, style: Neo.sans(size: 11, weight: FontWeight.w700)),
                ),
              ),

            // Chớp flash màn trập
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: _flashActive ? 0.96 : 0,
                  duration: Duration(milliseconds: _flashActive ? 0 : 320),
                  curve: Curves.easeOut,
                  child: const ColoredBox(color: Colors.white),
                ),
              ),
            ),
          ]);
        }),
      ),
    );
  }

  Widget _buildControls() {
    final retro = context.retro;
    final me = widget.currentUser;
    final busy = _isShooting || _isRecordingVideo;

    final filterRail = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.all(4),
      child: Row(children: [
        for (final f in filterPresets) ...[
          _RailChip(
            active: _filterId == f.id,
            activeColor: retro.accent,
            radius: 999,
            onTap: () {
              if (f.isVip && !me.isVip) {
                widget.onOpenVip();
                return;
              }
              setState(() => _filterId = f.id);
            },
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: f.swatchColor, shape: BoxShape.circle, border: Border.all(color: Neo.ink, width: 1)),
              ),
              const SizedBox(width: 6),
              Text(f.label, style: Neo.sans(size: 10.5, weight: FontWeight.w800)),
              if (f.isVip) ...[const SizedBox(width: 4), const Icon(LucideIcons.crown, size: 10, color: Neo.ink)],
            ]),
          ),
          const SizedBox(width: 6),
        ],
      ]),
    );

    final layoutRail = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.all(4),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (final l in layoutPresets) ...[
          _RailChip(
            active: _layoutId == l.id,
            activeColor: retro.accent2,
            inactiveColor: Neo.card,
            radius: 8,
            onTap: _isShooting
                ? null
                : () {
                    if (l.isVip && !me.isVip) {
                      widget.onOpenVip();
                      return;
                    }
                    setState(() => _layoutId = l.id);
                  },
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(getEffectiveLayout(l.id, _orientation).shortLabel, style: Neo.mono(size: 10, weight: FontWeight.w700)),
              if (l.isVip) ...[const SizedBox(width: 4), const Icon(LucideIcons.crown, size: 10, color: Neo.ink)],
            ]),
          ),
          const SizedBox(width: 6),
        ],
      ]),
    );

    final shutter = NeoButton.big(
      onTap: _captureMode == CaptureMode.strip ? (_isShooting ? null : _runAutoStripSession) : _toggleVideoRecording,
      color: Neo.card,
      radius: 999,
      width: 68,
      height: 68,
      padding: const EdgeInsets.all(6),
      disabledOpacity: 0.8,
      tooltip: _captureMode == CaptureMode.strip ? 'Chụp dải ảnh' : 'Quay video',
      child: _captureMode == CaptureMode.strip
          ? AnimatedScale(
              scale: _isShooting ? 0.9 : 1,
              duration: const Duration(milliseconds: 150),
              child: Container(
                decoration: BoxDecoration(
                  color: _isShooting ? Neo.coral : retro.accent,
                  shape: BoxShape.circle,
                  border: Border.all(color: Neo.ink, width: 2),
                ),
              ),
            )
          : AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: _isRecordingVideo ? 26 : 56,
              height: _isRecordingVideo ? 26 : 56,
              decoration: BoxDecoration(
                color: Neo.coral,
                borderRadius: BorderRadius.circular(_isRecordingVideo ? 6 : 999),
                border: Border.all(color: Neo.ink, width: 2),
              ),
            ),
    );

    final uploadBtn = NeoButton.big(
      onTap: busy ? null : _handleUploadPhotos,
      color: Neo.card,
      radius: 16,
      width: 44,
      height: 44,
      padding: EdgeInsets.zero,
      tooltip: 'Chọn ảnh từ máy để ghép dải',
      child: const Icon(LucideIcons.imagePlus, size: 20, color: Neo.ink),
    );

    final modeBtn = NeoButton.big(
      onTap: busy ? null : () => setState(() => _captureMode = _captureMode == CaptureMode.strip ? CaptureMode.video : CaptureMode.strip),
      color: _captureMode == CaptureMode.video ? Neo.coral : retro.accent2,
      radius: 16,
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      disabledOpacity: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(_captureMode == CaptureMode.strip ? LucideIcons.video : LucideIcons.camera, size: 16, color: Neo.ink),
          const SizedBox(height: 2),
          Text(_captureMode == CaptureMode.strip ? 'QUAY' : 'CHỤP', style: Neo.sans(size: 9, weight: FontWeight.w900)),
        ]),
      ),
    );

    final showLayoutRail = _captureMode == CaptureMode.strip && widget.activeCollab == null;

    if (_isDeviceLandscape) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(children: [
          filterRail,
          if (showLayoutRail) layoutRail,
          const Spacer(),
          Column(children: [uploadBtn, const SizedBox(height: 12), shutter, const SizedBox(height: 12), modeBtn]),
        ]),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        filterRail,
        const SizedBox(height: 4),
        if (showLayoutRail) ...[Center(child: layoutRail), const SizedBox(height: 6)],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [uploadBtn, shutter, modeBtn]),
        ),
      ]),
    );
  }
}

/// Chip chọn bộ lọc / layout
class _RailChip extends StatelessWidget {
  final bool active;
  final Color activeColor;
  final Color inactiveColor;
  final double radius;
  final VoidCallback? onTap;
  final Widget child;

  const _RailChip({
    required this.active,
    required this.activeColor,
    this.inactiveColor = Colors.white,
    required this.radius,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: active ? activeColor : inactiveColor,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: Neo.ink, width: 1.5),
          boxShadow: active ? Neo.shadow(2) : null,
        ),
        child: child,
      ),
    );
  }
}
