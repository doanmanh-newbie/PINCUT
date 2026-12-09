export type AppTab = 'wall' | 'booth' | 'ribbons';

export type AppRetroThemeId = 'yellow' | 'red' | 'green' | 'blue';

export type StripLayoutId = '1x4' | '2x2' | '1x2' | '2x3' | 'polaroid-duo';

export type FrameStyleId =
  | 'matte-white'
  | 'gloss-black'
  | 'cream-paper'
  | 'sakura-blush'
  | 'y2k-denim'
  | 'diner-checker'
  | 'vip-holo'
  | 'vip-film35'
  | 'vip-acrylic';

export type FilterPresetId =
  | 'studio'
  | 'vintage90s'
  | 'y2k-cool'
  | 'warm-peach'
  | 'mono'
  | 'vip-fuji'
  | 'vip-chrome';

export type PinHardwareId =
  | 'washi-cream'
  | 'washi-coral'
  | 'binder-clip'
  | 'push-pin'
  | 'vip-pearl'
  | 'vip-film-tape';

export type WallThemeId =
  | 'plaster'
  | 'grid'
  | 'midnight'
  | 'vip-cork'
  | 'vip-locker'
  | 'vip-wood';

export type CaptionFontId = 'hand' | 'mono' | 'sans';

export type ReactionType = 'heart' | 'sparkle' | 'flame' | 'star' | 'camera';

export type FlashMode = 'off' | 'ring' | 'burst';

export type TimerSeconds = 0 | 3 | 5 | 7;

export type CaptureMode = 'strip' | 'video';

export type StripOrientation = 'portrait' | 'landscape';

export interface UserProfile {
  id: string;
  name: string;
  username: string;
  avatar: string;
  bio: string;
  wallTheme: WallThemeId;
  isVip: boolean;
  hasNewStrip?: boolean;
  qrCodeSeed: string;
}

export interface StripNote {
  id: string;
  authorId: string;
  authorName: string;
  text: string;
  createdAt: string;
}

export interface StripReaction {
  type: ReactionType;
  count: number;
  reactedByMe?: boolean;
}

export interface TaggedFriendPin {
  userId: string;
  name: string;
  username: string;
  avatar: string;
  /** Percentage position inside the strip frame (8..92) */
  x: number;
  y: number;
}

export interface WallStripPosition {
  x: number;
  y: number;
  z: number;
}

export type StripVisibility = 'all' | 'selected';

export interface PhotoStrip {
  id: string;
  ownerId: string;
  ownerName: string;
  ownerUsername: string;
  ownerAvatar: string;
  visibility?: StripVisibility;
  recipientIds?: string[];
  taggedFriends?: TaggedFriendPin[];
  wallPos?: WallStripPosition;
  layout: StripLayoutId;
  orientation?: StripOrientation;
  frame: FrameStyleId;
  filter: FilterPresetId;
  pin: PinHardwareId;
  photos: string[];
  btsFrames: string[];
  recordedVideoUrl?: string;
  isVideoClip?: boolean;
  caption: string;
  captionFont: CaptionFontId;
  dateStamp: string;
  locationStamp: string;
  showDateStamp: boolean;
  createdAtLabel: string;
  tiltDeg: number;
  reactions: StripReaction[];
  notes: StripNote[];
  isCollab?: boolean;
  collabPartnerName?: string;
  isVipExport?: boolean;
}

export interface CollabDraft {
  id: string;
  starterId: string;
  starterName: string;
  starterAvatar: string;
  prompt: string;
  firstHalfPhotos: string[];
  frame: FrameStyleId;
  filter: FilterPresetId;
  createdAtLabel: string;
}
