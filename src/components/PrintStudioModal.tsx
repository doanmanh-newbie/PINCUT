import React, { useState } from 'react';
import {
  Calendar,
  Check,
  Crown,
  Download,
  Frame,
  Globe,
  Lock,
  MapPin,
  Paperclip,
  Play,
  RectangleHorizontal,
  RectangleVertical,
  Send,
  Tag,
  Type,
  Users,
  Video,
  X,
} from 'lucide-react';
import { PhotoStripCard } from '@/components/PhotoStripCard';
import { FRAME_PRESETS, getStripOuterWidth, PIN_PRESETS } from '@/data/boothPresets';
import {
  CaptionFontId,
  FrameStyleId,
  PhotoStrip,
  PinHardwareId,
  StripOrientation,
  StripVisibility,
  TaggedFriendPin,
  UserProfile,
} from '@/types/booth';
import { exportBtsVideoClip, exportStripAsPng } from '@/utils/stripExporter';

interface PrintStudioModalProps {
  draftStrip: PhotoStrip;
  friends: UserProfile[];
  isVipUser: boolean;
  defaultTargetFriendId?: string;
  onOpenVip: () => void;
  onDiscard: () => void;
  onPublish: (finalStrip: PhotoStrip) => void;
}

type StudioTab = 'frame' | 'text' | 'pin' | 'publish';

const DEFAULT_TAG_SLOTS: { x: number; y: number }[] = [
  { x: 84, y: 16 },
  { x: 16, y: 18 },
  { x: 84, y: 48 },
  { x: 16, y: 52 },
  { x: 82, y: 80 },
  { x: 18, y: 80 },
  { x: 50, y: 16 },
  { x: 50, y: 82 },
];

export const PrintStudioModal: React.FC<PrintStudioModalProps> = ({
  draftStrip,
  friends,
  isVipUser,
  defaultTargetFriendId,
  onOpenVip,
  onDiscard,
  onPublish,
}) => {
  const [frame, setFrame] = useState<FrameStyleId>(draftStrip.frame);
  const [pin, setPin] = useState<PinHardwareId>(draftStrip.pin);
  const [orientation, setOrientation] = useState<StripOrientation>(
    draftStrip.orientation ?? 'portrait'
  );
  const [caption, setCaption] = useState<string>(draftStrip.caption);
  const [captionFont, setCaptionFont] = useState<CaptionFontId>(draftStrip.captionFont);
  const [locationStamp, setLocationStamp] = useState<string>(draftStrip.locationStamp);
  const [showDateStamp, setShowDateStamp] = useState<boolean>(draftStrip.showDateStamp);
  const [playBts, setPlayBts] = useState<boolean>(false);
  const [forceStatic, setForceStatic] = useState<boolean>(false);
  const [activeTab, setActiveTab] = useState<StudioTab>(defaultTargetFriendId ? 'publish' : 'frame');

  const [visibility, setVisibility] = useState<StripVisibility>(
    defaultTargetFriendId ? 'selected' : 'all'
  );
  const [selectedRecipientIds, setSelectedRecipientIds] = useState<string[]>(
    defaultTargetFriendId ? [defaultTargetFriendId] : []
  );
  const [taggedFriends, setTaggedFriends] = useState<TaggedFriendPin[]>(() => {
    if (isVipUser && defaultTargetFriendId) {
      const friend = friends.find((f) => f.id === defaultTargetFriendId);
      if (friend) {
        return [
          {
            userId: friend.id,
            name: friend.name,
            username: friend.username,
            avatar: friend.avatar,
            x: DEFAULT_TAG_SLOTS[0].x,
            y: DEFAULT_TAG_SLOTS[0].y,
          },
        ];
      }
    }
    return draftStrip.taggedFriends ?? [];
  });
  const [toast, setToast] = useState<string | null>(null);

  const previewStrip: PhotoStrip = {
    ...draftStrip,
    orientation,
    frame,
    pin,
    caption,
    captionFont,
    locationStamp: locationStamp.trim().toUpperCase() || 'SAIGON',
    showDateStamp,
    visibility,
    recipientIds: visibility === 'selected' ? selectedRecipientIds : undefined,
    taggedFriends: isVipUser ? taggedFriends : [],
    isVipExport: isVipUser,
  };

  const showToast = (msg: string) => {
    setToast(msg);
    setTimeout(() => setToast(null), 2400);
  };

  const handleDownloadPng = async () => {
    showToast('Đang xuất dải ảnh PNG...');
    await exportStripAsPng(previewStrip, isVipUser);
    showToast(isVipUser ? 'Đã lưu bản 4K không watermark!' : 'Đã lưu ảnh PNG về máy!');
  };

  const handleDownloadBts = async () => {
    showToast('Đang tạo video hậu trường...');
    const ok = await exportBtsVideoClip(previewStrip);
    showToast(ok ? 'Đã lưu video BTS (.webm) về máy!' : 'Không thể xuất video trên trình duyệt này.');
  };

  const toggleRecipient = (friendId: string) => {
    setSelectedRecipientIds((prev) =>
      prev.includes(friendId) ? prev.filter((id) => id !== friendId) : [...prev, friendId]
    );
  };

  const toggleTaggedFriend = (friend: UserProfile) => {
    if (!isVipUser) {
      onOpenVip();
      return;
    }
    setTaggedFriends((prev) => {
      if (prev.some((t) => t.userId === friend.id)) {
        return prev.filter((t) => t.userId !== friend.id);
      }
      const slot = DEFAULT_TAG_SLOTS[prev.length % DEFAULT_TAG_SLOTS.length];
      return [
        ...prev,
        {
          userId: friend.id,
          name: friend.name,
          username: friend.username,
          avatar: friend.avatar,
          x: slot.x,
          y: slot.y,
        },
      ];
    });
  };

  const handleMovePreviewTag = (userId: string, x: number, y: number) => {
    setTaggedFriends((prev) =>
      prev.map((t) => (t.userId === userId ? { ...t, x, y } : t))
    );
  };

  const handlePublish = () => {
    if (visibility === 'selected' && selectedRecipientIds.length === 0) {
      setActiveTab('publish');
      showToast('Hãy chọn ít nhất 1 người bạn để gửi riêng!');
      return;
    }
    onPublish(previewStrip);
  };

  const isShowingLiveMotion = !forceStatic && (playBts || Boolean(draftStrip.isVideoClip));
  const isLandscape = orientation === 'landscape';
  const previewOuterWidth = getStripOuterWidth(
    draftStrip.layout,
    orientation,
    Boolean(draftStrip.isVideoClip),
    'preview'
  );

  return (
    <div className="absolute inset-0 z-50 flex flex-col bg-[#FAF3EB] text-[#1A1A1A]">
      {/* Top Studio Bar */}
      <div className="flex shrink-0 items-center justify-between gap-2 border-b-2 border-[#1A1A1A] bg-[#FCF6EE] px-3.5 py-2.5">
        <button
          type="button"
          onClick={onDiscard}
          className="neo-btn-sm flex items-center gap-1 rounded-full bg-white px-3 py-1 text-xs font-extrabold text-[#1A1A1A]"
        >
          <X className="h-3.5 w-3.5" />
          Chụp lại
        </button>

        <div className="text-center">
          <p className="neo-tag-lime inline-block rounded-full border border-[#1A1A1A] px-2 py-[0.5px] font-mono text-[9px] font-black tracking-[0.14em]">
            PRINT STUDIO
          </p>
          <p className="mt-0.5 text-[11px] font-black text-[#1A1A1A]">Trình bày dải ảnh</p>
        </div>

        <div className="flex items-center gap-1.5">
          <button
            type="button"
            onClick={() =>
              setOrientation((o) => (o === 'portrait' ? 'landscape' : 'portrait'))
            }
            className={`neo-btn-sm flex h-7.5 w-7.5 items-center justify-center rounded-full text-[#1A1A1A] ${
              isLandscape ? 'neo-bg-accent' : 'bg-white'
            }`}
            title={isLandscape ? 'Đang ngang (chạm để xoay dọc)' : 'Đang dọc (chạm để xoay ngang)'}
          >
            {isLandscape ? (
              <RectangleHorizontal className="h-3.5 w-3.5" />
            ) : (
              <RectangleVertical className="h-3.5 w-3.5" />
            )}
          </button>
          <button
            type="button"
            onClick={() => {
              if (draftStrip.isVideoClip) {
                setForceStatic((s) => !s);
              } else {
                setPlayBts((p) => !p);
              }
            }}
            className={`neo-btn-sm flex items-center gap-1 rounded-full px-2.5 py-1 text-xs font-extrabold text-[#1A1A1A] ${
              isShowingLiveMotion ? 'neo-tag-lime' : 'neo-bg-accent-2'
            }`}
          >
            <Play className="h-3 w-3 fill-current" />
            {draftStrip.isVideoClip
              ? forceStatic
                ? 'Video'
                : 'Ảnh'
              : playBts
                ? 'Ảnh'
                : 'BTS'}
          </button>
        </div>
      </div>

      {/* Photobooth Printer Slot + Sliding Strip Preview */}
      <div className="wall-plaster no-scrollbar relative min-h-0 flex-1 overflow-y-auto px-5 pb-4 pt-3">
        {/* Tactile Printer Slot */}
        <div
          className="mx-auto mb-2 flex flex-col items-center transition-all duration-300"
          style={{ maxWidth: `${Math.max(previewOuterWidth + 28, 220)}px` }}
        >
          <div className="neo-card z-10 w-full rounded-xl px-3 py-2">
            <div className="h-2 w-full rounded-full bg-[#1A1A1A]" />
          </div>
          <div className="-mt-1 w-full overflow-hidden px-2 pt-3">
            <div
              className="animate-print-out mx-auto w-full transition-all duration-300"
              style={{ maxWidth: `${previewOuterWidth}px` }}
            >
              <PhotoStripCard
                strip={previewStrip}
                size="preview"
                playBts={playBts}
                forceStatic={forceStatic}
                showPin={true}
                editableTags={isVipUser && taggedFriends.length > 0}
                onMoveTag={handleMovePreviewTag}
              />
            </div>
          </div>
        </div>

        {isVipUser && taggedFriends.length > 0 && (
          <p className="mx-auto mt-1 max-w-[260px] text-center text-[10.5px] font-semibold text-zinc-500">
            Mẹo: Kéo các avatar nhỏ trên ảnh để đặt đúng vị trí bạn thích
          </p>
        )}

        {toast && (
          <div className="neo-card-sm neo-tag-lime mx-auto mt-2 max-w-[280px] rounded-xl px-3 py-2 text-center text-xs font-bold" role="status">
            {toast}
          </div>
        )}
      </div>

      {/* Studio Customization Deck */}
      <div className="no-scrollbar max-h-[72%] shrink-0 overflow-y-auto border-t-2 border-[#1A1A1A] bg-[#FCF6EE] px-3.5 pb-4 pt-3">
        {/* 4 Compact Customization Tabs */}
        <div className="mb-3 grid grid-cols-4 gap-1 rounded-xl border-[1.8px] border-[#1A1A1A] bg-white p-1 shadow-[2px_2px_0px_#1A1A1A]">
          {[
            { id: 'frame' as StudioTab, label: 'Khung', icon: Frame },
            { id: 'text' as StudioTab, label: 'Chữ & Ngày', icon: Type },
            { id: 'pin' as StudioTab, label: 'Ghim treo', icon: Paperclip },
            { id: 'publish' as StudioTab, label: 'Gửi & Thẻ', icon: Users },
          ].map(({ id, label, icon: Icon }) => (
            <button
              key={id}
              type="button"
              onClick={() => setActiveTab(id)}
              aria-pressed={activeTab === id}
              className={`flex items-center justify-center gap-1 rounded-lg border px-0.5 py-1.5 text-[10.5px] font-extrabold transition ${
                activeTab === id
                  ? 'neo-bg-accent border-[#1A1A1A]'
                  : 'border-transparent text-zinc-700 hover:bg-[#FCF6EE]'
              }`}
            >
              <Icon className="hidden h-3.5 w-3.5 shrink-0 min-[380px]:block" />
              {label}
            </button>
          ))}
        </div>

        {/* Panel 1: Frames */}
        {activeTab === 'frame' && (
          <div className="no-scrollbar flex gap-2.5 overflow-x-auto p-1">
            {FRAME_PRESETS.map((preset) => {
              const locked = preset.isVip && !isVipUser;
              const active = frame === preset.id;
              return (
                <button
                  key={preset.id}
                  type="button"
                  onClick={() => {
                    if (locked) {
                      onOpenVip();
                      return;
                    }
                    setFrame(preset.id);
                  }}
                  aria-pressed={active}
                  className={`neo-btn-sm relative flex shrink-0 flex-col items-center gap-1.5 rounded-xl p-2 ${
                    active ? 'neo-bg-accent' : 'bg-white'
                  }`}
                >
                  <div
                    className="h-9 w-9 rounded-lg border border-[#1A1A1A]"
                    style={{ background: preset.previewSwatch }}
                  />
                  <span className="text-[10px] font-bold">{preset.label}</span>
                  {preset.isVip && (
                    <span className="neo-tag-lime absolute -right-1 -top-1 flex h-4.5 w-4.5 items-center justify-center rounded-full border border-[#1A1A1A]">
                      <Crown className="h-2.5 w-2.5" />
                    </span>
                  )}
                </button>
              );
            })}
          </div>
        )}

        {/* Panel 2: Textfield & Stamps */}
        {activeTab === 'text' && (
          <div className="space-y-2.5">
            <input
              type="text"
              maxLength={46}
              value={caption}
              onChange={(e) => setCaption(e.target.value)}
              placeholder="Viết dòng ghi chú in lên viền ảnh..."
              className="neo-card-sm w-full rounded-xl bg-white px-3 py-2 text-xs font-medium placeholder-zinc-500 focus:outline-2 focus:-outline-offset-4"
            />
            <div className="flex flex-wrap items-center gap-2">
              <div className="neo-card-sm flex items-center gap-0.5 rounded-lg bg-white p-0.5">
                {(
                  [
                    { id: 'hand', label: 'Viết tay' },
                    { id: 'mono', label: 'LED' },
                    { id: 'sans', label: 'Gọn' },
                  ] as { id: CaptionFontId; label: string }[]
                ).map((f) => (
                  <button
                    key={f.id}
                    type="button"
                    onClick={() => setCaptionFont(f.id)}
                    aria-pressed={captionFont === f.id}
                    className={`rounded-md border px-2 py-1 text-[11px] font-bold transition ${
                      captionFont === f.id
                        ? 'neo-bg-accent border-[#1A1A1A]'
                        : 'border-transparent text-zinc-700'
                    }`}
                  >
                    {f.label}
                  </button>
                ))}
              </div>

              <div className="neo-card-sm flex min-w-[86px] flex-1 items-center gap-1.5 rounded-lg bg-white px-2.5 py-1.5 focus-within:outline-2 focus-within:-outline-offset-4">
                <MapPin className="h-3.5 w-3.5 shrink-0" />
                <input
                  type="text"
                  maxLength={16}
                  value={locationStamp}
                  onChange={(e) => setLocationStamp(e.target.value)}
                  placeholder="SAIGON"
                  className="min-w-0 flex-1 bg-transparent font-mono text-[11px] font-semibold uppercase outline-none"
                />
              </div>

              <button
                type="button"
                onClick={() => setShowDateStamp((s) => !s)}
                aria-pressed={showDateStamp}
                className={`neo-btn-sm flex items-center gap-1 rounded-lg px-2.5 py-1.5 text-[11px] font-bold ${
                  showDateStamp ? 'neo-bg-accent-2' : 'bg-white'
                }`}
              >
                <Calendar className="h-3 w-3" />
                Ngày
              </button>
            </div>
          </div>
        )}

        {/* Panel 3: Hanging Pin Hardware */}
        {activeTab === 'pin' && (
          <div className="grid grid-cols-3 gap-2">
            {PIN_PRESETS.map((p) => {
              const locked = p.isVip && !isVipUser;
              const active = pin === p.id;
              return (
                <button
                  key={p.id}
                  type="button"
                  onClick={() => {
                    if (locked) {
                      onOpenVip();
                      return;
                    }
                    setPin(p.id);
                  }}
                  aria-pressed={active}
                  className={`neo-btn-sm flex min-w-0 items-center justify-between gap-1 rounded-xl px-2.5 py-2 text-left text-[11px] font-bold ${
                    active ? 'neo-bg-accent-2' : 'bg-white'
                  }`}
                >
                  <span className="truncate">{p.label}</span>
                  {p.isVip && <Crown className="h-3 w-3 shrink-0" />}
                </button>
              );
            })}
          </div>
        )}

        {/* Panel 4: Audience (All vs Specific Friends) + VIP Friend Tagging */}
        {activeTab === 'publish' && (
          <div className="space-y-2.5">
            {/* Audience Switcher */}
            <div className="grid grid-cols-2 gap-1.5">
              <button
                type="button"
                onClick={() => setVisibility('all')}
                aria-pressed={visibility === 'all'}
                className={`neo-btn-sm flex items-center justify-center gap-1.5 rounded-xl px-2.5 py-2 text-[11px] font-extrabold ${
                  visibility === 'all' ? 'neo-bg-accent' : 'bg-white'
                }`}
              >
                <Globe className="h-3.5 w-3.5" />
                Mọi bạn bè
              </button>
              <button
                type="button"
                onClick={() => setVisibility('selected')}
                aria-pressed={visibility === 'selected'}
                className={`neo-btn-sm flex items-center justify-center gap-1.5 rounded-xl px-2.5 py-2 text-[11px] font-extrabold ${
                  visibility === 'selected' ? 'neo-bg-accent-2' : 'bg-white'
                }`}
              >
                <Lock className="h-3.5 w-3.5" />
                Gửi từng người
              </button>
            </div>

            {/* Specific Recipients Picker */}
            {visibility === 'selected' && (
              <div className="no-scrollbar flex items-center gap-1.5 overflow-x-auto p-1">
                {friends.map((f) => {
                  const picked = selectedRecipientIds.includes(f.id);
                  return (
                    <button
                      key={f.id}
                      type="button"
                      onClick={() => toggleRecipient(f.id)}
                      aria-pressed={picked}
                      className={`neo-btn-sm flex shrink-0 items-center gap-1.5 rounded-full py-1 pl-1 pr-2.5 text-[11px] font-bold ${
                        picked ? 'neo-bg-accent-2' : 'bg-white'
                      }`}
                    >
                      <img
                        src={f.avatar}
                        alt={f.name}
                        className="h-5 w-5 rounded-full border border-[#1A1A1A] object-cover"
                      />
                      <span>{f.name.split(' ').slice(-1)[0]}</span>
                      {picked && <Check className="h-3 w-3" />}
                    </button>
                  );
                })}
              </div>
            )}

            {/* VIP Feature: Tag Friends & Sync to Their Wall with Floating Mini Avatars */}
            <div className="neo-card-sm rounded-xl bg-[#FFF8D6] p-2">
              <div className="mb-1.5 flex items-center justify-between gap-2">
                <span className="flex items-center gap-1 text-[10.5px] font-extrabold text-zinc-900">
                  <Tag className="h-3 w-3 shrink-0" />
                  Gắn thẻ & lưu vào tường bạn
                  {isVipUser && taggedFriends.length > 0 && (
                    <span className="neo-tag-lime rounded-full border border-[#1A1A1A] px-1.5 py-[0.5px] font-mono text-[9px]">
                      {taggedFriends.length}
                    </span>
                  )}
                </span>
                <span className="neo-bg-accent inline-flex items-center gap-0.5 rounded-full border border-[#1A1A1A] px-1.5 py-0.5 font-mono text-[8.5px] font-extrabold">
                  <Crown className="h-2.5 w-2.5" />
                  VIP
                </span>
              </div>

              <div className="no-scrollbar flex items-center gap-1.5 overflow-x-auto p-1">
                {friends.map((f) => {
                  const isTagged = isVipUser && taggedFriends.some((t) => t.userId === f.id);
                  return (
                    <button
                      key={f.id}
                      type="button"
                      onClick={() => toggleTaggedFriend(f)}
                      aria-pressed={isTagged}
                      className={`neo-btn-sm flex shrink-0 items-center gap-1.5 rounded-full py-1 pl-1 pr-2.5 text-[10.5px] font-bold ${
                        isTagged ? 'neo-tag-lime' : 'bg-white'
                      }`}
                    >
                      <img
                        src={f.avatar}
                        alt={f.name}
                        className="h-4.5 w-4.5 rounded-full border border-[#1A1A1A] object-cover"
                      />
                      <span>{f.name.split(' ').slice(-1)[0]}</span>
                      {isTagged ? (
                        <Check className="h-3 w-3" />
                      ) : !isVipUser ? (
                        <Lock className="h-2.5 w-2.5" />
                      ) : null}
                    </button>
                  );
                })}
              </div>
            </div>
          </div>
        )}

        {/* Primary Bottom Action Row */}
        <div className="mt-3.5 flex items-center gap-2">
          <button
            type="button"
            onClick={handleDownloadPng}
            className="neo-btn neo-bg-accent-2 flex items-center justify-center gap-1 rounded-xl px-3 py-2.5 text-xs font-black"
            title="Lưu ảnh PNG về máy"
          >
            <Download className="h-4 w-4" />
            Ảnh
          </button>
          <button
            type="button"
            onClick={handleDownloadBts}
            className="neo-btn flex items-center justify-center gap-1 rounded-xl bg-white px-3 py-2.5 text-xs font-black text-[#1A1A1A]"
            title="Lưu video hậu trường về máy"
          >
            <Video className="h-4 w-4" />
            Video
          </button>
          <button
            type="button"
            onClick={handlePublish}
            className="neo-btn neo-bg-accent flex flex-1 items-center justify-center gap-1.5 rounded-xl px-4 py-2.5 text-xs font-black disabled:opacity-40"
          >
            <Send className="h-3.5 w-3.5" />
            {visibility === 'selected'
              ? `Gửi riêng (${selectedRecipientIds.length})`
              : 'Ghim lên tường'}
          </button>
        </div>
      </div>
    </div>
  );
};
