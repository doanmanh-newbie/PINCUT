// Kiểu dữ liệu chuyển từ src/types/booth.ts

enum AppTab { wall, booth, ribbons }

enum AppRetroThemeId { yellow, red, green, blue }

enum StripLayoutId { l1x4, l2x2, l1x2, l2x3, polaroidDuo }

enum FrameStyleId {
  matteWhite,
  glossBlack,
  creamPaper,
  sakuraBlush,
  y2kDenim,
  dinerChecker,
  vipHolo,
  vipFilm35,
  vipAcrylic,
}

enum FilterPresetId { studio, vintage90s, y2kCool, warmPeach, mono, vipFuji, vipChrome }

enum PinHardwareId { washiCream, washiCoral, binderClip, pushPin, vipPearl, vipFilmTape }

enum WallThemeId { plaster, grid, midnight, vipCork, vipLocker, vipWood }

enum CaptionFontId { hand, mono, sans }

enum ReactionType { heart, sparkle, flame, star, camera }

enum FlashMode { off, ring, burst }

enum CaptureMode { strip, video }

enum StripOrientation { portrait, landscape }

enum StripVisibility { all, selected }

class UserProfile {
  final String id;
  final String name;
  final String username;
  final String avatar;
  final String bio;
  final WallThemeId wallTheme;
  final bool isVip;
  final bool hasNewStrip;
  final String qrCodeSeed;

  const UserProfile({
    required this.id,
    required this.name,
    required this.username,
    required this.avatar,
    required this.bio,
    required this.wallTheme,
    required this.isVip,
    this.hasNewStrip = false,
    required this.qrCodeSeed,
  });

  UserProfile copyWith({WallThemeId? wallTheme, bool? isVip, bool? hasNewStrip, String? avatar}) => UserProfile(
        id: id,
        name: name,
        username: username,
        avatar: avatar ?? this.avatar,
        bio: bio,
        wallTheme: wallTheme ?? this.wallTheme,
        isVip: isVip ?? this.isVip,
        hasNewStrip: hasNewStrip ?? this.hasNewStrip,
        qrCodeSeed: qrCodeSeed,
      );
}

class StripNote {
  final String id;
  final String authorId;
  final String authorName;
  final String text;
  final String createdAt;

  const StripNote({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.text,
    required this.createdAt,
  });
}

class StripReaction {
  final ReactionType type;
  final int count;
  final bool reactedByMe;

  const StripReaction({required this.type, required this.count, this.reactedByMe = false});
}

class TaggedFriendPin {
  final String userId;
  final String name;
  final String username;
  final String avatar;

  /// Vị trí phần trăm trong khung ảnh (8..92)
  final double x;
  final double y;

  const TaggedFriendPin({
    required this.userId,
    required this.name,
    required this.username,
    required this.avatar,
    required this.x,
    required this.y,
  });

  TaggedFriendPin copyWith({double? x, double? y}) => TaggedFriendPin(
        userId: userId,
        name: name,
        username: username,
        avatar: avatar,
        x: x ?? this.x,
        y: y ?? this.y,
      );
}

class WallStripPosition {
  final double x;
  final double y;
  final int z;

  const WallStripPosition({required this.x, required this.y, required this.z});
}

const _unset = Object();

class PhotoStrip {
  final String id;
  final String ownerId;
  final String ownerName;
  final String ownerUsername;
  final String ownerAvatar;
  final StripVisibility visibility;
  final List<String>? recipientIds;
  final List<TaggedFriendPin> taggedFriends;
  final WallStripPosition? wallPos;
  final StripLayoutId layout;
  final StripOrientation orientation;
  final FrameStyleId frame;
  final FilterPresetId filter;
  final PinHardwareId pin;
  final List<String> photos;
  final List<String> btsFrames;
  final bool isVideoClip;
  final String caption;
  final CaptionFontId captionFont;
  final String dateStamp;
  final String locationStamp;
  final bool showDateStamp;
  final String createdAtLabel;
  final double tiltDeg;
  final List<StripReaction> reactions;
  final List<StripNote> notes;
  final bool isCollab;
  final String? collabPartnerName;
  final bool isVipExport;

  const PhotoStrip({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.ownerUsername,
    required this.ownerAvatar,
    this.visibility = StripVisibility.all,
    this.recipientIds,
    this.taggedFriends = const [],
    this.wallPos,
    required this.layout,
    this.orientation = StripOrientation.portrait,
    required this.frame,
    required this.filter,
    required this.pin,
    required this.photos,
    required this.btsFrames,
    this.isVideoClip = false,
    required this.caption,
    required this.captionFont,
    required this.dateStamp,
    required this.locationStamp,
    required this.showDateStamp,
    required this.createdAtLabel,
    required this.tiltDeg,
    required this.reactions,
    required this.notes,
    this.isCollab = false,
    this.collabPartnerName,
    this.isVipExport = false,
  });

  PhotoStrip copyWith({
    String? ownerId,
    StripVisibility? visibility,
    Object? recipientIds = _unset,
    List<TaggedFriendPin>? taggedFriends,
    Object? wallPos = _unset,
    StripOrientation? orientation,
    FrameStyleId? frame,
    PinHardwareId? pin,
    String? caption,
    CaptionFontId? captionFont,
    String? locationStamp,
    bool? showDateStamp,
    List<StripReaction>? reactions,
    List<StripNote>? notes,
    bool? isVipExport,
  }) =>
      PhotoStrip(
        id: id,
        ownerId: ownerId ?? this.ownerId,
        ownerName: ownerName,
        ownerUsername: ownerUsername,
        ownerAvatar: ownerAvatar,
        visibility: visibility ?? this.visibility,
        recipientIds: identical(recipientIds, _unset) ? this.recipientIds : recipientIds as List<String>?,
        taggedFriends: taggedFriends ?? this.taggedFriends,
        wallPos: identical(wallPos, _unset) ? this.wallPos : wallPos as WallStripPosition?,
        layout: layout,
        orientation: orientation ?? this.orientation,
        frame: frame ?? this.frame,
        filter: filter,
        pin: pin ?? this.pin,
        photos: photos,
        btsFrames: btsFrames,
        isVideoClip: isVideoClip,
        caption: caption ?? this.caption,
        captionFont: captionFont ?? this.captionFont,
        dateStamp: dateStamp,
        locationStamp: locationStamp ?? this.locationStamp,
        showDateStamp: showDateStamp ?? this.showDateStamp,
        createdAtLabel: createdAtLabel,
        tiltDeg: tiltDeg,
        reactions: reactions ?? this.reactions,
        notes: notes ?? this.notes,
        isCollab: isCollab,
        collabPartnerName: collabPartnerName,
        isVipExport: isVipExport ?? this.isVipExport,
      );
}

class CollabDraft {
  final String id;
  final String starterId;
  final String starterName;
  final String starterAvatar;
  final String prompt;
  final List<String> firstHalfPhotos;
  final FrameStyleId frame;
  final FilterPresetId filter;
  final String createdAtLabel;

  const CollabDraft({
    required this.id,
    required this.starterId,
    required this.starterName,
    required this.starterAvatar,
    required this.prompt,
    required this.firstHalfPhotos,
    required this.frame,
    required this.filter,
    required this.createdAtLabel,
  });
}
