import { useEffect, useMemo, useState } from 'react';
import { Camera, Crown, LayoutGrid, QrCode, Settings, Users } from 'lucide-react';
import { BoothCameraView } from '@/components/BoothCameraView';
import { FriendsQrModal } from '@/components/FriendsQrModal';
import { FriendsRibbonView } from '@/components/FriendsRibbonView';
import { PrintStudioModal } from '@/components/PrintStudioModal';
import { SettingsModal } from '@/components/SettingsModal';
import { StripInspectorModal } from '@/components/StripInspectorModal';
import { VipModal } from '@/components/VipModal';
import { WallView } from '@/components/WallView';
import { getAppRetroTheme } from '@/data/boothPresets';
import {
  CURRENT_USER_ID,
  DIRECTORY_SUGGESTIONS,
  INITIAL_COLLAB_DRAFTS,
  INITIAL_STRIPS,
  INITIAL_USERS,
} from '@/data/mockData';
import {
  AppRetroThemeId,
  AppTab,
  CollabDraft,
  PhotoStrip,
  ReactionType,
  UserProfile,
  WallStripPosition,
  WallThemeId,
} from '@/types/booth';

const RETRO_THEME_STORAGE_KEY = 'pincut-retro-theme';

function loadInitialRetroTheme(): AppRetroThemeId {
  try {
    const saved = window.localStorage.getItem(RETRO_THEME_STORAGE_KEY);
    if (saved === 'yellow' || saved === 'red' || saved === 'green' || saved === 'blue') {
      return saved;
    }
  } catch {
    // ignore storage errors
  }
  return 'yellow';
}

export default function App() {
  const [activeTab, setActiveTab] = useState<AppTab>('booth');
  const [retroTheme, setRetroTheme] = useState<AppRetroThemeId>(loadInitialRetroTheme);
  const [users, setUsers] = useState<UserProfile[]>(INITIAL_USERS);
  const [suggestions, setSuggestions] = useState<UserProfile[]>(DIRECTORY_SUGGESTIONS);
  const [strips, setStrips] = useState<PhotoStrip[]>(INITIAL_STRIPS);
  const [collabDrafts, setCollabDrafts] = useState<CollabDraft[]>(INITIAL_COLLAB_DRAFTS);

  // Navigation sub-states
  const [selectedWallUserId, setSelectedWallUserId] = useState<string>(CURRENT_USER_ID);
  const [shootTargetFriendId, setShootTargetFriendId] = useState<string | undefined>(undefined);
  const [activeCollab, setActiveCollab] = useState<CollabDraft | null>(null);

  // Modals / Overlays
  const [draftStrip, setDraftStrip] = useState<PhotoStrip | null>(null);
  const [inspectedStripId, setInspectedStripId] = useState<string | null>(null);
  const [showFriendsModal, setShowFriendsModal] = useState<boolean>(false);
  const [showVipModal, setShowVipModal] = useState<boolean>(false);
  const [showSettingsModal, setShowSettingsModal] = useState<boolean>(false);
  const [toastMsg, setToastMsg] = useState<string | null>(null);

  useEffect(() => {
    document.documentElement.setAttribute('data-retro-theme', retroTheme);
    try {
      window.localStorage.setItem(RETRO_THEME_STORAGE_KEY, retroTheme);
    } catch {
      // ignore storage errors
    }
  }, [retroTheme]);

  const currentUser = useMemo(
    () => users.find((u) => u.id === CURRENT_USER_ID) ?? users[0],
    [users]
  );
  const friends = useMemo(() => users.filter((u) => u.id !== CURRENT_USER_ID), [users]);
  const inspectedStrip = useMemo(
    () => strips.find((s) => s.id === inspectedStripId) ?? null,
    [inspectedStripId, strips]
  );
  const targetFriend = useMemo(
    () => friends.find((f) => f.id === shootTargetFriendId),
    [friends, shootTargetFriendId]
  );

  const notify = (msg: string) => {
    setToastMsg(msg);
    window.setTimeout(() => setToastMsg(null), 2600);
  };

  // Handlers
  const handleToggleVip = () => {
    setUsers((prev) =>
      prev.map((u) => (u.id === CURRENT_USER_ID ? { ...u, isVip: !u.isVip } : u))
    );
    notify(currentUser.isVip ? 'Đã chuyển về bản Thường' : 'Đã mở khóa PINCUT+ VIP (Demo)!');
  };

  const handleChangeMyWallTheme = (theme: WallThemeId) => {
    setUsers((prev) =>
      prev.map((u) => (u.id === CURRENT_USER_ID ? { ...u, wallTheme: theme } : u))
    );
  };

  const handleSelectRetroTheme = (themeId: AppRetroThemeId) => {
    setRetroTheme(themeId);
    const preset = getAppRetroTheme(themeId);
    notify(`Đã đổi khung màu ${preset.label}!`);
  };

  const handlePublishStrip = (finalStrip: PhotoStrip) => {
    const stripToSave: PhotoStrip = {
      ...finalStrip,
      ownerId: CURRENT_USER_ID,
      wallPos: { x: 10, y: 12, z: strips.length + 10 },
    };

    // Shift existing strips on my wall down subtly so the newly published strip lands cleanly on top
    setStrips((prev) => [
      stripToSave,
      ...prev.map((s) =>
        s.ownerId === CURRENT_USER_ID && s.wallPos
          ? { ...s, wallPos: { ...s.wallPos, y: s.wallPos.y + 42 } }
          : s
      ),
    ]);

    if (activeCollab) {
      setCollabDrafts((prev) => prev.filter((c) => c.id !== activeCollab.id));
      setActiveCollab(null);
    }

    setDraftStrip(null);
    setShootTargetFriendId(undefined);

    const taggedCount = stripToSave.taggedFriends?.length ?? 0;
    if (stripToSave.visibility === 'selected') {
      const recipientCount = stripToSave.recipientIds?.length ?? 1;
      setActiveTab('ribbons');
      notify(
        taggedCount > 0
          ? `Đã gửi riêng cho ${recipientCount} bạn & gắn thẻ vào tường của họ!`
          : `Đã gửi riêng dải ảnh lên dây của ${recipientCount} bạn!`
      );
    } else {
      setSelectedWallUserId(CURRENT_USER_ID);
      setActiveTab('wall');
      notify(
        taggedCount > 0
          ? `Đã ghim lên tường của bạn & đồng bộ sang tường ${taggedCount} bạn được thẻ!`
          : 'Đã ghim dải ảnh mới lên tường của bạn!'
      );
    }
  };

  const handleMoveStripPosition = (stripId: string, pos: WallStripPosition) => {
    setStrips((prev) =>
      prev.map((s) => (s.id === stripId ? { ...s, wallPos: pos } : s))
    );
  };

  const handleResetMyWallPositions = () => {
    let idx = 0;
    setStrips((prev) =>
      prev.map((s) => {
        const isOnMyWall =
          s.ownerId === CURRENT_USER_ID ||
          s.taggedFriends?.some((t) => t.userId === CURRENT_USER_ID);
        if (!isOnMyWall) return s;
        const col = idx % 2;
        const row = Math.floor(idx / 2);
        idx += 1;
        const isLandscape = s.orientation === 'landscape';
        return {
          ...s,
          wallPos: {
            x: isLandscape ? (col === 0 ? 10 : 138) : col === 0 ? 10 : 166,
            y: row * 245 + (col === 1 ? 18 : 8),
            z: idx,
          },
        };
      })
    );
    notify('Đã xếp gọn lại các khung ảnh trên tường!');
  };

  const handleMoveStripTag = (
    stripId: string,
    taggedUserId: string,
    x: number,
    y: number
  ) => {
    setStrips((prev) =>
      prev.map((s) => {
        if (s.id !== stripId || !s.taggedFriends) return s;
        return {
          ...s,
          taggedFriends: s.taggedFriends.map((t) =>
            t.userId === taggedUserId ? { ...t, x, y } : t
          ),
        };
      })
    );
  };

  const handleToggleReaction = (stripId: string, type: ReactionType) => {
    setStrips((prev) =>
      prev.map((strip) => {
        if (strip.id !== stripId) return strip;
        const exists = strip.reactions.find((r) => r.type === type);
        if (!exists) {
          return {
            ...strip,
            reactions: [...strip.reactions, { type, count: 1, reactedByMe: true }],
          };
        }
        return {
          ...strip,
          reactions: strip.reactions.map((r) =>
            r.type === type
              ? {
                  ...r,
                  reactedByMe: !r.reactedByMe,
                  count: r.reactedByMe ? Math.max(0, r.count - 1) : r.count + 1,
                }
              : r
          ),
        };
      })
    );
  };

  const handleAddNote = (stripId: string, text: string) => {
    setStrips((prev) =>
      prev.map((strip) => {
        if (strip.id !== stripId) return strip;
        return {
          ...strip,
          notes: [
            {
              id: `note-${Date.now()}`,
              authorId: currentUser.id,
              authorName: currentUser.name,
              text,
              createdAt: 'Vừa xong',
            },
            ...strip.notes,
          ],
        };
      })
    );
  };

  const handleAddFriend = (person: UserProfile) => {
    if (users.some((u) => u.id === person.id)) return;
    setUsers((prev) => [...prev, { ...person, hasNewStrip: true }]);
    setSuggestions((prev) => prev.filter((s) => s.id !== person.id));

    // Seed a welcome strip on the new friend's wall so visiting their wall is lively
    const starterStrip: PhotoStrip = {
      id: `strip-welcome-${person.id}`,
      ownerId: person.id,
      ownerName: person.name,
      ownerUsername: person.username,
      ownerAvatar: person.avatar,
      layout: '1x4',
      frame: 'cream-paper',
      filter: 'warm-peach',
      pin: 'washi-cream',
      photos: [
        person.avatar,
        '/images/booth-blue-duo.png',
        '/images/booth-mint-heart.png',
        '/images/booth-yellow-silly.png',
      ],
      btsFrames: [person.avatar, '/images/booth-blue-duo.png', '/images/booth-yellow-silly.png'],
      caption: `Chào mừng tới tường ảnh của ${person.name}!`,
      captionFont: 'hand',
      dateStamp: '2025.05.14',
      locationStamp: 'SAIGON',
      showDateStamp: true,
      createdAtLabel: 'Hôm nay',
      tiltDeg: -1.4,
      reactions: [{ type: 'heart', count: 4 }],
      notes: [],
    };
    setStrips((prev) => [starterStrip, ...prev]);
    notify(`Đã kết bạn với ${person.name}!`);
  };

  const handleAddByUsername = (rawUsername: string) => {
    const username = rawUsername.toLowerCase().replace(/\s+/g, '');
    const displayName = username
      .split(/[._-]/)
      .map((s) => (s ? s[0].toUpperCase() + s.slice(1) : ''))
      .join(' ');
    const newUser: UserProfile = {
      id: `u-custom-${Date.now()}`,
      name: displayName || username,
      username,
      avatar: '/images/booth-lavender-trio.png',
      bio: 'Bạn mới kết nối qua QR / Username',
      wallTheme: 'plaster',
      isVip: false,
      hasNewStrip: true,
      qrCodeSeed: `pincut-${username}`,
    };
    handleAddFriend(newUser);
  };

  const handleVisitWall = (userId: string) => {
    setSelectedWallUserId(userId);
    setActiveTab('wall');
  };

  const handleShootForFriend = (friendId: string) => {
    setActiveCollab(null);
    setShootTargetFriendId(friendId);
    setActiveTab('booth');
  };

  const handleJoinCollab = (draft: CollabDraft) => {
    setActiveCollab(draft);
    setShootTargetFriendId(draft.starterId);
    setActiveTab('booth');
  };

  return (
    <div
      data-retro-theme={retroTheme}
      className="neo-backdrop flex min-h-dvh w-full items-center justify-center p-1.5 sm:p-4 [@media(orientation:landscape)_and_(max-height:560px)]:p-0"
    >
      {/* Mobile Device Viewport Shell framed inside the prominent Retro color border */}
      <div className="relative flex h-[calc(100dvh-12px)] w-full flex-col overflow-hidden rounded-[26px] border-[2.5px] border-[#1A1A1A] bg-[#FAF3EB] text-[#1A1A1A] shadow-[5px_5px_0px_#1A1A1A] sm:h-[min(860px,94dvh)] sm:w-[412px] sm:rounded-[32px] sm:shadow-[8px_8px_0px_#1A1A1A] [@media(orientation:landscape)_and_(max-height:560px)]:h-dvh [@media(orientation:landscape)_and_(max-height:560px)]:w-full [@media(orientation:landscape)_and_(max-height:560px)]:rounded-none [@media(orientation:landscape)_and_(max-height:560px)]:border-0 [@media(orientation:landscape)_and_(max-height:560px)]:shadow-none">
        {/* Minimal Top Bar */}
        <header className="z-30 flex items-center justify-between gap-1.5 border-b-2 border-[#1A1A1A] bg-[#FAF3EB] px-3 py-2 text-[#1A1A1A]">
          {/* Brand Wordmark */}
          <button
            type="button"
            onClick={() => setActiveTab('booth')}
            className="flex items-center gap-1.5"
          >
            <span className="neo-btn-sm neo-bg-accent flex h-6.5 w-6.5 items-center justify-center rounded-lg">
              <span className="h-2 w-2 rounded-full bg-[#1A1A1A]" />
            </span>
            <span className="font-display text-[15px] font-extrabold tracking-[0.06em] text-[#1A1A1A]">
              PINCUT
            </span>
          </button>

          {/* Center Friends & QR Pill */}
          <button
            type="button"
            onClick={() => setShowFriendsModal(true)}
            className="neo-btn-sm neo-bg-accent-2 flex items-center gap-1.5 rounded-full px-2.5 py-1 text-[10.5px] font-extrabold"
          >
            <Users className="h-3.5 w-3.5" />
            <span>{friends.length} bạn bè</span>
            <QrCode className="h-3.5 w-3.5" />
          </button>

          {/* Right VIP + Retro Theme Settings */}
          <div className="flex items-center gap-1.5">
            <button
              type="button"
              onClick={() => setShowVipModal(true)}
              className={`neo-btn-sm flex items-center gap-1 rounded-full px-2 py-1 font-mono text-[9.5px] font-bold ${
                currentUser.isVip ? 'neo-tag-lime' : 'neo-bg-accent'
              }`}
            >
              <Crown className="h-3 w-3" />
              {currentUser.isVip ? 'VIP' : 'PLUS'}
            </button>
            <button
              type="button"
              onClick={() => setShowSettingsModal(true)}
              className="neo-btn-sm flex h-7 w-7 items-center justify-center rounded-full bg-white text-[#1A1A1A]"
              title="Cài đặt & khung màu Retro"
              aria-label="Cài đặt"
            >
              <Settings className="h-3.5 w-3.5" />
            </button>
          </div>
        </header>

        {/* Main Active Screen (Only 3 Core Screens!) */}
        <main className="relative flex-1 overflow-hidden">
          {activeTab === 'booth' && (
            <BoothCameraView
              currentUser={currentUser}
              activeCollab={activeCollab}
              targetFriendName={targetFriend?.name}
              onClearTargetFriend={() => setShootTargetFriendId(undefined)}
              onClearCollab={() => {
                setActiveCollab(null);
                setShootTargetFriendId(undefined);
              }}
              onOpenVip={() => setShowVipModal(true)}
              onStripCaptured={(draft) => setDraftStrip(draft)}
            />
          )}

          {activeTab === 'wall' && (
            <WallView
              currentUser={currentUser}
              friends={friends}
              selectedWallUserId={selectedWallUserId}
              strips={strips}
              onSelectWallUser={setSelectedWallUserId}
              onChangeMyWallTheme={handleChangeMyWallTheme}
              onMoveStripPosition={handleMoveStripPosition}
              onResetMyWallPositions={handleResetMyWallPositions}
              onMoveStripTag={handleMoveStripTag}
              onInspectStrip={(strip) => setInspectedStripId(strip.id)}
              onShootForFriend={handleShootForFriend}
              onOpenVip={() => setShowVipModal(true)}
              onGoShoot={() => setActiveTab('booth')}
            />
          )}

          {activeTab === 'ribbons' && (
            <FriendsRibbonView
              currentUser={currentUser}
              friends={friends}
              strips={strips}
              onInspectStrip={(strip) => setInspectedStripId(strip.id)}
              onVisitWall={handleVisitWall}
              onShootForFriend={handleShootForFriend}
            />
          )}
        </main>

        {/* Floating Pill Soft Neo-Brutalism Bottom Dock (with signature yellow highlighter active state) */}
        <div className="z-30 bg-[#FAF3EB] px-3 pb-2.5 pt-1.5">
          <nav className="grid grid-cols-3 items-center rounded-full border-[2px] border-[#1A1A1A] bg-[#FCF6EE] px-2 py-1 shadow-[0_3px_0_#1A1A1A]">
            <button
              type="button"
              onClick={() => {
                setSelectedWallUserId(currentUser.id);
                setActiveTab('wall');
              }}
              className="relative flex flex-col items-center justify-center py-1 text-[10.5px] font-extrabold text-[#1A1A1A]"
            >
              {activeTab === 'wall' && (
                <span className="neo-nav-highlight pointer-events-none absolute inset-x-2 inset-y-0.5" />
              )}
              <LayoutGrid className="relative z-10 h-4.5 w-4.5 stroke-[2.2]" />
              <span className="relative z-10 mt-0.5 leading-none">Tường tôi</span>
            </button>

            <button
              type="button"
              onClick={() => setActiveTab('booth')}
              className="relative flex flex-col items-center justify-center py-1 text-[10.5px] font-extrabold text-[#1A1A1A]"
            >
              {activeTab === 'booth' && (
                <span className="neo-nav-highlight pointer-events-none absolute inset-x-2 inset-y-0.5" />
              )}
              <Camera className="relative z-10 h-4.5 w-4.5 stroke-[2.2]" />
              <span className="relative z-10 mt-0.5 leading-none">Chụp</span>
            </button>

            <button
              type="button"
              onClick={() => setActiveTab('ribbons')}
              className="relative flex flex-col items-center justify-center py-1 text-[10.5px] font-extrabold text-[#1A1A1A]"
            >
              {activeTab === 'ribbons' && (
                <span className="neo-nav-highlight pointer-events-none absolute inset-x-2 inset-y-0.5" />
              )}
              <Users className="relative z-10 h-4.5 w-4.5 stroke-[2.2]" />
              <span className="relative z-10 mt-0.5 leading-none">Bạn bè</span>
            </button>
          </nav>
        </div>

        {/* Floating App Toast */}
        {toastMsg && (
          <div className="pointer-events-none absolute inset-x-6 top-16 z-50 flex justify-center">
            <div className="neo-card-sm neo-tag-lime rounded-full px-4 py-1.5 text-xs font-extrabold">
              {toastMsg}
            </div>
          </div>
        )}

        {/* Post-Capture Print & Presentation Studio */}
        {draftStrip && (
          <PrintStudioModal
            draftStrip={draftStrip}
            friends={friends}
            isVipUser={currentUser.isVip}
            defaultTargetFriendId={shootTargetFriendId}
            onOpenVip={() => setShowVipModal(true)}
            onDiscard={() => setDraftStrip(null)}
            onPublish={handlePublishStrip}
          />
        )}

        {/* Strip Full Inspector (BTS Replay + 3D Backside Notes + Reactions + Save PNG/Video) */}
        {inspectedStrip && (
          <StripInspectorModal
            strip={inspectedStrip}
            isVipUser={currentUser.isVip}
            onClose={() => setInspectedStripId(null)}
            onToggleReaction={handleToggleReaction}
            onAddNote={handleAddNote}
            onVisitWall={handleVisitWall}
          />
        )}

        {/* Friends List + Search by Name + QR Ticket & Link Drawer */}
        {showFriendsModal && (
          <FriendsQrModal
            currentUser={currentUser}
            friends={friends}
            suggestions={suggestions}
            onClose={() => setShowFriendsModal(false)}
            onAddFriend={handleAddFriend}
            onAddByUsername={handleAddByUsername}
            onVisitWall={handleVisitWall}
          />
        )}

        {/* VIP Pass Comparison & Interactive Demo Toggle */}
        {showVipModal && (
          <VipModal
            isVip={currentUser.isVip}
            onToggleVip={handleToggleVip}
            onClose={() => setShowVipModal(false)}
          />
        )}

        {/* Settings & Retro App Color Themes */}
        {showSettingsModal && (
          <SettingsModal
            currentUser={currentUser}
            retroTheme={retroTheme}
            onSelectRetroTheme={handleSelectRetroTheme}
            onChangeWallTheme={handleChangeMyWallTheme}
            onOpenVip={() => setShowVipModal(true)}
            onClose={() => setShowSettingsModal(false)}
          />
        )}
      </div>
    </div>
  );
}
