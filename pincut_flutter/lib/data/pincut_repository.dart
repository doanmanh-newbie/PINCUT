import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../env/supabase_config.dart';
import '../models/booth.dart';
import '../widgets/photo_image.dart';

/// Lớp đọc/ghi dữ liệu PINCUT trên Supabase.
/// Mọi quyền truy cập đều do Row Level Security trong database quyết định
/// (xem supabase/migrations). App chỉ gửi yêu cầu, server từ chối nếu không hợp lệ.
class PincutRepository {
  final SupabaseClient db;
  PincutRepository(this.db);

  static const defaultAvatar = 'assets/images/booth-cream-solo.png';

  String get uid => db.auth.currentUser!.id;

  // ------------------------------------------------------------------
  // Chuyển đổi enum <-> mã lưu trong database ('vip-cork', '1x4', ...)
  // ------------------------------------------------------------------
  static String toDb(Enum e) {
    if (e is StripLayoutId) {
      return switch (e) {
        StripLayoutId.l1x4 => '1x4',
        StripLayoutId.l2x2 => '2x2',
        StripLayoutId.l1x2 => '1x2',
        StripLayoutId.l2x3 => '2x3',
        StripLayoutId.polaroidDuo => 'polaroid-duo',
      };
    }
    return e.name.replaceAllMapped(RegExp('[A-Z]'), (m) => '-${m[0]!.toLowerCase()}');
  }

  static T fromDb<T extends Enum>(List<T> values, Object? code, T fallback) {
    for (final v in values) {
      if (toDb(v) == code) return v;
    }
    return fallback;
  }

  /// Nhãn thời gian tương đối tiếng Việt
  static String relativeLabel(DateTime t) {
    final d = DateTime.now().difference(t.toLocal());
    if (d.inMinutes < 1) return 'Vừa xong';
    if (d.inMinutes < 60) return '${d.inMinutes} phút trước';
    if (d.inHours < 24) return '${d.inHours} giờ trước';
    if (d.inDays == 1) return 'Hôm qua';
    if (d.inDays < 7) return '${d.inDays} ngày trước';
    if (d.inDays < 30) return '${d.inDays ~/ 7} tuần trước';
    final l = t.toLocal();
    return '${l.day.toString().padLeft(2, '0')}/${l.month.toString().padLeft(2, '0')}/${l.year}';
  }

  UserProfile _profile(Map<String, dynamic> row) {
    final username = row['username'] as String? ?? '';
    final name = (row['name'] as String?)?.trim();
    return UserProfile(
      id: row['id'] as String,
      name: name == null || name.isEmpty ? username : name,
      username: username,
      avatar: (row['avatar_url'] as String?) ?? defaultAvatar,
      bio: row['bio'] as String? ?? '',
      wallTheme: fromDb(WallThemeId.values, row['wall_theme'], WallThemeId.plaster),
      isVip: row['is_vip'] as bool? ?? false,
      qrCodeSeed: 'pincut-${row['qr_code_seed'] ?? username}',
    );
  }

  // ------------------------------------------------------------------
  // Hồ sơ & bạn bè
  // ------------------------------------------------------------------
  Future<UserProfile> loadMe() async {
    final row = await db.from('profiles').select().eq('id', uid).single();
    return _profile(row);
  }

  Future<List<UserProfile>> loadFriends() async {
    final rows = await db
        .from('friendships')
        .select('friend:profiles!friendships_friend_id_fkey(*)')
        .eq('user_id', uid)
        .order('created_at');
    return [for (final r in rows) if (r['friend'] != null) _profile(r['friend'] as Map<String, dynamic>)];
  }

  /// Gợi ý kết bạn: người dùng mới nhất chưa là bạn
  Future<List<UserProfile>> loadSuggestions(Set<String> friendIds) async {
    final rows = await db.from('profiles').select().neq('id', uid).order('created_at', ascending: false).limit(40);
    return [for (final r in rows) if (!friendIds.contains(r['id'])) _profile(r)];
  }

  Future<UserProfile> addFriendByUsername(String username) async {
    final row = await db.rpc('add_friend', params: {'target_username': username});
    return _profile(Map<String, dynamic>.from(row as Map));
  }

  Future<void> updateWallTheme(WallThemeId theme) async {
    await db.from('profiles').update({'wall_theme': toDb(theme)}).eq('id', uid);
  }

  /// Đổi ảnh đại diện: nén vuông 512px, tải lên bucket "avatars", xoá ảnh cũ, cập nhật hồ sơ.
  /// Trả về URL công khai của ảnh mới.
  Future<String> updateAvatar(Uint8List raw) async {
    final me = uid;
    final bucket = db.storage.from(SupabaseConfig.avatarsBucket);
    final jpg = await compute(_compressAvatar, raw);
    // Tên file mới mỗi lần để tránh ảnh cũ còn trong cache
    final path = '$me/avatar-${DateTime.now().millisecondsSinceEpoch}.jpg';
    await bucket.uploadBinary(path, jpg, fileOptions: const FileOptions(contentType: 'image/jpeg'));
    final url = bucket.getPublicUrl(path);
    await db.from('profiles').update({'avatar_url': url}).eq('id', uid);

    // Dọn ảnh đại diện cũ (lỗi ở bước này không ảnh hưởng ảnh mới)
    try {
      final files = await bucket.list(path: me);
      final stale = [for (final f in files) if (f.id != null && '$me/${f.name}' != path) '$me/${f.name}'];
      if (stale.isNotEmpty) await bucket.remove(stale);
    } catch (e) {
      debugPrint('Dọn ảnh đại diện cũ lỗi: $e');
    }
    return url;
  }

  /// Liệt kê mọi file trong thư mục `<uid>/` của một bucket (kể cả thư mục con 1 cấp)
  Future<List<String>> _listOwnFiles(String bucketId) async {
    final me = uid;
    final bucket = db.storage.from(bucketId);
    const opts = SearchOptions(limit: 1000);
    final paths = <String>[];
    for (final entry in await bucket.list(path: me, searchOptions: opts)) {
      if (entry.id != null) {
        paths.add('$me/${entry.name}');
      } else {
        // Thư mục con (mỗi lần đăng dải ảnh là một thư mục)
        for (final f in await bucket.list(path: '$me/${entry.name}', searchOptions: opts)) {
          if (f.id != null) paths.add('$me/${entry.name}/${f.name}');
        }
      }
    }
    return paths;
  }

  /// Xoá vĩnh viễn tài khoản: xoá toàn bộ ảnh trong Storage, rồi xoá tài khoản
  /// (database tự xoá hồ sơ, bạn bè, dải ảnh, cảm xúc, lời nhắn).
  Future<void> deleteAccount() async {
    for (final bucketId in [SupabaseConfig.stripsBucket, SupabaseConfig.avatarsBucket]) {
      final paths = await _listOwnFiles(bucketId);
      for (var i = 0; i < paths.length; i += 100) {
        await db.storage.from(bucketId).remove(paths.sublist(i, (i + 100).clamp(0, paths.length)));
      }
    }
    await db.rpc('delete_my_account');
    // Tài khoản đã bị xoá trên server → chỉ cần xoá phiên trên máy
    await db.auth.signOut(scope: SignOutScope.local);
  }

  // ------------------------------------------------------------------
  // Dải ảnh
  // ------------------------------------------------------------------
  static const _stripSelect = '*, '
      'owner:profiles(name, username, avatar_url), '
      'strip_recipients(user_id), '
      'strip_tags(user_id, x, y, profile:profiles(name, username, avatar_url)), '
      'reactions(user_id, type), '
      'notes(id, author_id, text, created_at, author:profiles(name, username))';

  /// Tải mọi dải ảnh mình có quyền xem (RLS lọc sẵn ở server)
  Future<List<PhotoStrip>> loadStrips() async {
    final rows = await db.from('strips').select(_stripSelect).order('created_at', ascending: false).limit(200);
    final posRows = await db.from('wall_positions').select().eq('user_id', uid);
    final positions = {
      for (final p in posRows)
        p['strip_id'] as String: WallStripPosition(
          x: (p['x'] as num).toDouble(),
          y: (p['y'] as num).toDouble(),
          z: (p['z'] as num).toInt(),
        ),
    };

    // Ký URL tạm cho toàn bộ ảnh trong một lần
    final paths = <String>{
      for (final r in rows) ...[
        ...List<String>.from(r['photos'] as List? ?? const []),
        ...List<String>.from(r['bts_frames'] as List? ?? const []),
      ],
    }.toList();
    final urls = <String, String>{};
    for (var i = 0; i < paths.length; i += 100) {
      final chunk = paths.sublist(i, (i + 100).clamp(0, paths.length));
      final signed =
          await db.storage.from(SupabaseConfig.stripsBucket).createSignedUrlsResult(chunk, SupabaseConfig.signedUrlTtl);
      for (final s in signed) {
        if (s is SignedUrlSuccess) urls[s.path] = s.signedUrl;
      }
    }
    String url(String p) => urls[p] ?? p;

    return [for (final r in rows) _strip(r, positions[r['id']], url)];
  }

  PhotoStrip _strip(Map<String, dynamic> r, WallStripPosition? pos, String Function(String) url) {
    final owner = (r['owner'] as Map?) ?? const {};
    final me = uid;

    // Gộp cảm xúc theo loại
    final counts = <ReactionType, int>{};
    final mine = <ReactionType>{};
    for (final x in (r['reactions'] as List? ?? const [])) {
      final type = fromDb(ReactionType.values, x['type'], ReactionType.heart);
      counts[type] = (counts[type] ?? 0) + 1;
      if (x['user_id'] == me) mine.add(type);
    }

    // Lời nhắn mới nhất lên đầu
    final noteRows = (r['notes'] as List? ?? const []).toList()
      ..sort((a, b) => (b['created_at'] as String).compareTo(a['created_at'] as String));
    final orderedNotes = [
      for (final n in noteRows)
        StripNote(
          id: n['id'] as String,
          authorId: n['author_id'] as String,
          authorName: () {
            final a = (n['author'] as Map?) ?? const {};
            final name = (a['name'] as String?)?.trim() ?? '';
            return name.isNotEmpty ? name : (a['username'] as String? ?? '');
          }(),
          text: n['text'] as String,
          createdAt: relativeLabel(DateTime.parse(n['created_at'] as String)),
        ),
    ];

    final ownerName = (owner['name'] as String?)?.trim();
    return PhotoStrip(
      id: r['id'] as String,
      ownerId: r['owner_id'] as String,
      ownerName: ownerName == null || ownerName.isEmpty ? (owner['username'] as String? ?? '') : ownerName,
      ownerUsername: owner['username'] as String? ?? '',
      ownerAvatar: (owner['avatar_url'] as String?) ?? defaultAvatar,
      visibility: r['visibility'] == 'selected' ? StripVisibility.selected : StripVisibility.all,
      recipientIds: [for (final x in (r['strip_recipients'] as List? ?? const [])) x['user_id'] as String],
      taggedFriends: [
        for (final t in (r['strip_tags'] as List? ?? const []))
          TaggedFriendPin(
            userId: t['user_id'] as String,
            name: ((t['profile'] as Map?)?['name'] as String?) ?? '',
            username: ((t['profile'] as Map?)?['username'] as String?) ?? '',
            avatar: ((t['profile'] as Map?)?['avatar_url'] as String?) ?? defaultAvatar,
            x: (t['x'] as num).toDouble(),
            y: (t['y'] as num).toDouble(),
          ),
      ],
      wallPos: pos,
      layout: fromDb(StripLayoutId.values, r['layout'], StripLayoutId.l1x4),
      orientation: r['orientation'] == 'landscape' ? StripOrientation.landscape : StripOrientation.portrait,
      frame: fromDb(FrameStyleId.values, r['frame'], FrameStyleId.matteWhite),
      filter: fromDb(FilterPresetId.values, r['filter'], FilterPresetId.studio),
      pin: fromDb(PinHardwareId.values, r['pin'], PinHardwareId.washiCoral),
      photos: [for (final p in (r['photos'] as List? ?? const [])) url(p as String)],
      btsFrames: [for (final p in (r['bts_frames'] as List? ?? const [])) url(p as String)],
      isVideoClip: r['is_video_clip'] as bool? ?? false,
      caption: r['caption'] as String? ?? '',
      captionFont: fromDb(CaptionFontId.values, r['caption_font'], CaptionFontId.hand),
      dateStamp: r['date_stamp'] as String? ?? '',
      locationStamp: r['location_stamp'] as String? ?? '',
      showDateStamp: r['show_date_stamp'] as bool? ?? true,
      createdAtLabel: relativeLabel(DateTime.parse(r['created_at'] as String)),
      tiltDeg: (r['tilt_deg'] as num?)?.toDouble() ?? 0,
      reactions: [
        for (final e in counts.entries) StripReaction(type: e.key, count: e.value, reactedByMe: mine.contains(e.key)),
      ],
      notes: orderedNotes,
      isCollab: r['is_collab'] as bool? ?? false,
      collabPartnerName: r['collab_partner_name'] as String?,
      isVipExport: r['is_vip_export'] as bool? ?? false,
    );
  }

  Future<Uint8List?> _sourceBytes(String src) async {
    if (src.startsWith('mem://')) return PhotoStore.get(src);
    if (src.startsWith('assets/')) {
      final data = await rootBundle.load(src);
      return data.buffer.asUint8List();
    }
    return null;
  }

  /// Đăng dải ảnh mới: nén & tải ảnh lên Storage, rồi ghi dải, người nhận, gắn thẻ, vị trí tường.
  Future<void> publishStrip(PhotoStrip draft) async {
    final me = uid;
    final folder = '$me/${DateTime.now().millisecondsSinceEpoch}';
    final sources = <String>{...draft.photos, ...draft.btsFrames.take(12)}.toList();
    final pathOf = <String, String>{};

    for (var i = 0; i < sources.length; i++) {
      final raw = await _sourceBytes(sources[i]);
      if (raw == null) continue;
      final jpg = await compute(_compressJpeg, raw);
      final path = '$folder/$i.jpg';
      await db.storage.from(SupabaseConfig.stripsBucket).uploadBinary(
            path,
            jpg,
            fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: false),
          );
      pathOf[sources[i]] = path;
    }

    final row = await db
        .from('strips')
        .insert({
          'owner_id': me,
          'visibility': draft.visibility == StripVisibility.selected ? 'selected' : 'all',
          'layout': toDb(draft.layout),
          'orientation': draft.orientation.name,
          'frame': toDb(draft.frame),
          'filter': toDb(draft.filter),
          'pin': toDb(draft.pin),
          'photos': [for (final p in draft.photos) if (pathOf[p] != null) pathOf[p]],
          'bts_frames': [for (final p in draft.btsFrames.take(12)) if (pathOf[p] != null) pathOf[p]],
          'is_video_clip': draft.isVideoClip,
          'caption': draft.caption,
          'caption_font': toDb(draft.captionFont),
          'date_stamp': draft.dateStamp,
          'location_stamp': draft.locationStamp,
          'show_date_stamp': draft.showDateStamp,
          'tilt_deg': draft.tiltDeg,
          'is_collab': draft.isCollab,
          'collab_partner_name': draft.collabPartnerName,
          'is_vip_export': draft.isVipExport,
        })
        .select('id')
        .single();
    final stripId = row['id'] as String;

    final recipients = draft.recipientIds ?? const [];
    if (draft.visibility == StripVisibility.selected && recipients.isNotEmpty) {
      await db.from('strip_recipients').insert([for (final r in recipients) {'strip_id': stripId, 'user_id': r}]);
    }
    if (draft.taggedFriends.isNotEmpty) {
      await db.from('strip_tags').insert([
        for (final t in draft.taggedFriends) {'strip_id': stripId, 'user_id': t.userId, 'x': t.x, 'y': t.y},
      ]);
    }
    if (draft.wallPos != null) {
      await saveWallPositions({stripId: draft.wallPos!});
    }
  }

  Future<void> saveWallPositions(Map<String, WallStripPosition> positions) async {
    if (positions.isEmpty) return;
    await db.from('wall_positions').upsert([
      for (final e in positions.entries) {'user_id': uid, 'strip_id': e.key, 'x': e.value.x, 'y': e.value.y, 'z': e.value.z},
    ]);
  }

  Future<void> updateTag(String stripId, String userId, double x, double y) async {
    await db.from('strip_tags').update({'x': x, 'y': y}).eq('strip_id', stripId).eq('user_id', userId);
  }

  Future<void> setReaction(String stripId, ReactionType type, bool on) async {
    if (on) {
      await db.from('reactions').upsert({'strip_id': stripId, 'user_id': uid, 'type': toDb(type)});
    } else {
      await db.from('reactions').delete().eq('strip_id', stripId).eq('user_id', uid).eq('type', toDb(type));
    }
  }

  Future<StripNote> addNote(String stripId, String text, String authorName) async {
    final row = await db.from('notes').insert({'strip_id': stripId, 'author_id': uid, 'text': text}).select().single();
    return StripNote(
      id: row['id'] as String,
      authorId: uid,
      authorName: authorName,
      text: text,
      createdAt: 'Vừa xong',
    );
  }

  Future<void> signOut() => db.auth.signOut();
}

/// Nén ảnh về JPEG, cạnh dài tối đa 1080px (chạy trong isolate trên Android)
Uint8List _compressJpeg(Uint8List bytes) {
  final src = img.decodeImage(bytes);
  if (src == null) return bytes;
  final longest = src.width > src.height ? src.width : src.height;
  final resized = longest > 1080
      ? img.copyResize(
          src,
          width: src.width >= src.height ? 1080 : null,
          height: src.height > src.width ? 1080 : null,
          interpolation: img.Interpolation.average,
        )
      : src;
  return img.encodeJpg(resized, quality: 82);
}

/// Cắt vuông giữa ảnh và nén về JPEG 512×512 cho ảnh đại diện
Uint8List _compressAvatar(Uint8List bytes) {
  final src = img.decodeImage(bytes);
  if (src == null) return bytes;
  final side = src.width < src.height ? src.width : src.height;
  final square = img.copyCrop(src, x: (src.width - side) ~/ 2, y: (src.height - side) ~/ 2, width: side, height: side);
  final resized = side > 512 ? img.copyResize(square, width: 512, height: 512, interpolation: img.Interpolation.average) : square;
  return img.encodeJpg(resized, quality: 85);
}

/// Dịch lỗi Supabase sang câu tiếng Việt thân thiện
String friendlyError(Object e) {
  final msg = switch (e) {
    PostgrestException(:final message) => message,
    AuthException(:final message) => message,
    StorageException(:final message) => message,
    _ => e.toString(),
  };
  if (msg.contains('PINCUT+ VIP')) return msg;
  if (msg.contains('Không tìm thấy') || msg.contains('Không thể tự kết bạn')) return msg;
  if (msg.contains('Invalid login credentials')) return 'Sai email hoặc mật khẩu.';
  if (msg.contains('Email not confirmed')) return 'Email chưa được xác nhận — hãy mở thư xác nhận trong hộp thư.';
  if (msg.contains('User already registered')) return 'Email này đã có tài khoản, hãy đăng nhập.';
  if (msg.contains('Password should be')) return 'Mật khẩu cần ít nhất 6 ký tự.';
  if (msg.contains('rate limit')) return 'Thao tác quá nhanh, thử lại sau ít phút nhé.';
  if (msg.contains('SocketException') || msg.contains('Failed host lookup') || msg.contains('ClientException')) {
    return 'Không có kết nối mạng.';
  }
  return 'Có lỗi xảy ra: $msg';
}
