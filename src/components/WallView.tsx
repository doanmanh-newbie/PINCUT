import React, { useMemo, useRef, useState } from 'react';
import {
  ArrowLeft,
  Camera,
  Crown,
  Grid2x2,
  Move,
  Palette,
  RotateCcw,
  Tag,
  Users,
} from 'lucide-react';
import { PhotoStripCard } from '@/components/PhotoStripCard';
import { getStripOuterWidth, getWallTheme, WALL_THEMES } from '@/data/boothPresets';
import { PhotoStrip, UserProfile, WallStripPosition, WallThemeId } from '@/types/booth';

interface WallViewProps {
  currentUser: UserProfile;
  friends: UserProfile[];
  selectedWallUserId: string;
  strips: PhotoStrip[];
  onSelectWallUser: (userId: string) => void;
  onChangeMyWallTheme: (theme: WallThemeId) => void;
  onMoveStripPosition: (stripId: string, pos: WallStripPosition) => void;
  onResetMyWallPositions: () => void;
  onMoveStripTag: (stripId: string, taggedUserId: string, x: number, y: number) => void;
  onInspectStrip: (strip: PhotoStrip) => void;
  onShootForFriend: (friendId: string) => void;
  onOpenVip: () => void;
  onGoShoot: () => void;
}

type WallFilter = 'all' | 'video' | 'tagged';

function getCardWidth(strip: PhotoStrip): number {
  return getStripOuterWidth(
    strip.layout,
    strip.orientation ?? 'portrait',
    Boolean(strip.isVideoClip),
    'wall'
  );
}

function getDefaultWallPosition(index: number): WallStripPosition {
  const col = index % 2;
  const row = Math.floor(index / 2);
  return {
    x: col === 0 ? 10 : 166,
    y: row * 245 + (col === 1 ? 18 : 8),
    z: index + 1,
  };
}

export const WallView: React.FC<WallViewProps> = ({
  currentUser,
  friends,
  selectedWallUserId,
  strips,
  onSelectWallUser,
  onChangeMyWallTheme,
  onMoveStripPosition,
  onResetMyWallPositions,
  onMoveStripTag,
  onInspectStrip,
  onShootForFriend,
  onOpenVip,
  onGoShoot,
}) => {
  const [wallFilter, setWallFilter] = useState<WallFilter>('all');
  const [showThemePicker, setShowThemePicker] = useState<boolean>(false);
  const [freeMoveMode, setFreeMoveMode] = useState<boolean>(true);
  const [draggingId, setDraggingId] = useState<string | null>(null);

  const boardRef = useRef<HTMLDivElement | null>(null);
  const dragStateRef = useRef<{
    stripId: string;
    startClientX: number;
    startClientY: number;
    originX: number;
    originY: number;
    nextZ: number;
    moved: boolean;
  } | null>(null);
  const suppressClickIdRef = useRef<string | null>(null);

  const allProfiles = useMemo(() => [currentUser, ...friends], [currentUser, friends]);
  const activeProfile =
    allProfiles.find((u) => u.id === selectedWallUserId) ?? currentUser;
  const isMyWall = activeProfile.id === currentUser.id;
  const theme = getWallTheme(activeProfile.wallTheme);

  const wallStrips = useMemo(() => {
    const visibleOnWall = strips.filter((s) => {
      const isOwnedByProfile = s.ownerId === activeProfile.id;
      const isTaggedOnProfile = s.taggedFriends?.some((t) => t.userId === activeProfile.id);
      if (!isOwnedByProfile && !isTaggedOnProfile) return false;

      // Visibility check when currentUser views a friend's wall
      if (!isMyWall && s.visibility === 'selected') {
        const canView =
          s.ownerId === currentUser.id ||
          s.recipientIds?.includes(currentUser.id) ||
          s.taggedFriends?.some((t) => t.userId === currentUser.id);
        if (!canView) return false;
      }
      return true;
    });

    if (wallFilter === 'video') {
      return visibleOnWall.filter(
        (s) => Boolean(s.isVideoClip) || Boolean(s.recordedVideoUrl) || s.btsFrames.length > 1
      );
    }
    if (wallFilter === 'tagged') {
      return visibleOnWall.filter((s) => (s.taggedFriends?.length ?? 0) > 0);
    }
    return visibleOnWall;
  }, [activeProfile.id, currentUser.id, isMyWall, strips, wallFilter]);

  const leftCol = wallStrips.filter((_, idx) => idx % 2 === 0);
  const rightCol = wallStrips.filter((_, idx) => idx % 2 === 1);

  const maxZ = useMemo(
    () => wallStrips.reduce((acc, s, idx) => Math.max(acc, s.wallPos?.z ?? idx + 1), 1),
    [wallStrips]
  );

  const canvasHeight = useMemo(() => {
    if (wallStrips.length === 0) return 260;
    const maxBottom = wallStrips.reduce((acc, s, idx) => {
      const pos = s.wallPos ?? getDefaultWallPosition(idx);
      const estHeight =
        s.orientation === 'landscape'
          ? s.layout === '2x2' || s.layout === '2x3'
            ? 220
            : 175
          : s.layout === '1x4'
            ? 440
            : s.layout === '2x3'
              ? 320
              : 270;
      return Math.max(acc, pos.y + estHeight);
    }, 380);
    return maxBottom + 36;
  }, [wallStrips]);

  const handleStripPointerDown = (
    e: React.PointerEvent<HTMLDivElement>,
    strip: PhotoStrip,
    idx: number
  ) => {
    if (!isMyWall || !freeMoveMode) return;
    const currentPos = strip.wallPos ?? getDefaultWallPosition(idx);
    const nextZ = maxZ + 1;
    dragStateRef.current = {
      stripId: strip.id,
      startClientX: e.clientX,
      startClientY: e.clientY,
      originX: currentPos.x,
      originY: currentPos.y,
      nextZ,
      moved: false,
    };
    e.currentTarget.setPointerCapture(e.pointerId);
  };

  const handleStripPointerMove = (e: React.PointerEvent<HTMLDivElement>, strip: PhotoStrip) => {
    const drag = dragStateRef.current;
    if (!drag || drag.stripId !== strip.id) return;

    const dx = e.clientX - drag.startClientX;
    const dy = e.clientY - drag.startClientY;
    if (!drag.moved && Math.hypot(dx, dy) < 6) return;

    if (!drag.moved) {
      drag.moved = true;
      setDraggingId(strip.id);
    }

    const boardWidth = boardRef.current?.clientWidth ?? 370;
    const cardW = getCardWidth(strip);
    const maxX = Math.max(8, boardWidth - cardW);
    const nextX = Math.round(Math.max(0, Math.min(maxX, drag.originX + dx)));
    const nextY = Math.round(Math.max(4, drag.originY + dy));

    onMoveStripPosition(strip.id, {
      x: nextX,
      y: nextY,
      z: drag.nextZ,
    });
  };

  const handleStripPointerUp = (e: React.PointerEvent<HTMLDivElement>, stripId: string) => {
    const drag = dragStateRef.current;
    if (!drag || drag.stripId !== stripId) return;
    if (drag.moved) {
      suppressClickIdRef.current = stripId;
      window.setTimeout(() => {
        if (suppressClickIdRef.current === stripId) {
          suppressClickIdRef.current = null;
        }
      }, 120);
    }
    dragStateRef.current = null;
    setDraggingId(null);
    if (e.currentTarget.hasPointerCapture(e.pointerId)) {
      e.currentTarget.releasePointerCapture(e.pointerId);
    }
  };

  const handleInspect = (strip: PhotoStrip) => {
    if (suppressClickIdRef.current === strip.id) return;
    onInspectStrip(strip);
  };

  return (
    <div className={`flex h-full flex-col transition-colors duration-300 ${theme.wallClass}`}>
      {/* Compact Unified Wall Header (Friend browsing moved cleanly into Bạn bè tab) */}
      <div
        className={`border-b-2 border-[#1A1A1A] px-3 py-2 ${
          theme.isDark
            ? 'bg-[#1D1D20] text-white'
            : 'bg-[#FCF6EE] text-[#1A1A1A]'
        }`}
      >
        <div className="flex items-center justify-between gap-2">
          <div className="flex min-w-0 items-center gap-2">
            {!isMyWall && (
              <button
                type="button"
                onClick={() => {
                  onSelectWallUser(currentUser.id);
                  setShowThemePicker(false);
                }}
                className="neo-btn-sm neo-bg-accent flex h-7 w-7 shrink-0 items-center justify-center rounded-full"
                title="Quay lại tường của tôi"
              >
                <ArrowLeft className="h-3.5 w-3.5" />
              </button>
            )}

            <div className="relative shrink-0">
              <img
                src={activeProfile.avatar}
                alt={activeProfile.name}
                className="h-8.5 w-8.5 rounded-full border-[1.8px] border-[#1A1A1A] object-cover shadow-[1.5px_1.5px_0px_#1A1A1A]"
              />
              {activeProfile.isVip && (
                <span className="neo-bg-accent absolute -bottom-0.5 -right-0.5 flex h-3.5 w-3.5 items-center justify-center rounded-full border border-[#1A1A1A]">
                  <Crown className="h-2 w-2" />
                </span>
              )}
            </div>

            <div className="min-w-0">
              <div className="flex items-center gap-1.5">
                <h2 className="truncate font-display text-[13px] font-extrabold tracking-tight">
                  {isMyWall ? 'Tường của tôi' : `Tường của ${activeProfile.name}`}
                </h2>
                <span className="neo-tag-lime shrink-0 rounded-full border border-[#1A1A1A] px-1.5 py-[0.5px] font-mono text-[8.5px] font-extrabold">
                  {wallStrips.length} ảnh
                </span>
              </div>
              <p
                className={`truncate text-[10px] font-medium ${
                  theme.isDark ? 'text-zinc-300' : 'text-zinc-600'
                }`}
              >
                {isMyWall && freeMoveMode
                  ? 'Kéo khung ảnh & avatar nhỏ tự do'
                  : `@${activeProfile.username} · ${activeProfile.bio}`}
              </p>
            </div>
          </div>

          {isMyWall ? (
            <div className="flex shrink-0 items-center gap-1.5">
              <button
                type="button"
                onClick={() => setFreeMoveMode((m) => !m)}
                className={`neo-btn-sm flex items-center gap-1 rounded-[10px] px-2 py-1 text-[10px] font-extrabold text-[#1A1A1A] ${
                  freeMoveMode ? 'neo-bg-accent' : 'bg-white'
                }`}
                title="Chuyển chế độ kéo tự do / xếp lưới"
              >
                {freeMoveMode ? <Move className="h-3 w-3" /> : <Grid2x2 className="h-3 w-3" />}
                {freeMoveMode ? 'Tự do' : 'Lưới'}
              </button>
              {freeMoveMode && wallStrips.length > 0 && (
                <button
                  type="button"
                  onClick={onResetMyWallPositions}
                  className="neo-btn-sm flex h-6.5 w-6.5 items-center justify-center rounded-full bg-white text-[#1A1A1A]"
                  title="Xếp gọn lại tường"
                >
                  <RotateCcw className="h-3 w-3" />
                </button>
              )}
              <button
                type="button"
                onClick={() => setShowThemePicker((s) => !s)}
                className={`neo-btn-sm flex h-6.5 w-6.5 items-center justify-center rounded-full text-[#1A1A1A] ${
                  showThemePicker ? 'neo-tag-lime' : 'neo-bg-accent-2'
                }`}
                title="Đổi nền tường"
              >
                <Palette className="h-3 w-3" />
              </button>
            </div>
          ) : (
            <button
              type="button"
              onClick={() => onShootForFriend(activeProfile.id)}
              className="neo-btn-sm neo-bg-accent flex shrink-0 items-center gap-1 rounded-[10px] px-2.5 py-1 text-[10px] font-extrabold"
            >
              <Camera className="h-3 w-3" />
              Chụp gửi
            </button>
          )}
        </div>

        {/* Inline Wall Theme Customizer (Own Wall Only) */}
        {isMyWall && showThemePicker && (
          <div className="mt-2 border-t-[1.5px] border-dashed border-[#1A1A1A]/25 pt-2">
            <div className="no-scrollbar flex items-center gap-1.5 overflow-x-auto pb-0.5">
              {WALL_THEMES.map((wt) => {
                const locked = wt.isVip && !currentUser.isVip;
                const active = currentUser.wallTheme === wt.id;
                return (
                  <button
                    key={wt.id}
                    type="button"
                    onClick={() => {
                      if (locked) {
                        onOpenVip();
                        return;
                      }
                      onChangeMyWallTheme(wt.id);
                    }}
                    className={`relative flex shrink-0 items-center gap-1 rounded-full border-[1.5px] border-[#1A1A1A] px-2 py-0.5 text-[10px] font-extrabold text-[#1A1A1A] transition ${
                      active
                        ? 'neo-bg-accent shadow-[1.5px_1.5px_0px_#1A1A1A]'
                        : 'bg-white'
                    }`}
                  >
                    <span
                      className="h-2.5 w-2.5 rounded-full border border-[#1A1A1A]"
                      style={{ backgroundColor: wt.swatch }}
                    />
                    {wt.label}
                    {wt.isVip && <Crown className="h-2.5 w-2.5 text-[#1A1A1A]" />}
                  </button>
                );
              })}
            </div>
          </div>
        )}

        {/* Compact 3-Filter Bar */}
        <div className="mt-2 flex items-center gap-1.5">
          {(
            [
              { id: 'all', label: 'Tất cả' },
              { id: 'video', label: 'Video' },
              { id: 'tagged', label: 'Gắn thẻ' },
            ] as { id: WallFilter; label: string }[]
          ).map((f) => (
            <button
              key={f.id}
              type="button"
              onClick={() => setWallFilter(f.id)}
              className={`rounded-full border-[1.5px] border-[#1A1A1A] px-2.5 py-0.5 text-[10px] font-extrabold transition ${
                wallFilter === f.id
                  ? 'neo-bg-accent shadow-[1.5px_1.5px_0px_#1A1A1A]'
                  : 'bg-white text-[#1A1A1A]'
              }`}
            >
              {f.label}
            </button>
          ))}
        </div>
      </div>

      {/* Scrollable Wall Gallery Surface */}
      <div className="no-scrollbar flex-1 overflow-y-auto px-3 pb-5 pt-2.5">
        {/* Hanging Photobooth Strips Masonry */}
        {wallStrips.length === 0 ? (
          <div className="neo-card mt-6 flex flex-col items-center rounded-[18px] px-6 py-8 text-center text-[#1A1A1A]">
            <span className="neo-card-sm neo-bg-accent-2 mb-2.5 flex h-11 w-11 items-center justify-center rounded-2xl">
              <Users className="h-5 w-5" />
            </span>
            <p className="font-display text-sm font-extrabold">Chưa có tấm ảnh nào ở mục này</p>
            <p className="mt-1 text-xs text-zinc-600">
              Vào buồng chụp bấm ngay một dải 4-cut để treo lên tường nhé!
            </p>
            <button
              type="button"
              onClick={onGoShoot}
              className="neo-btn neo-bg-accent mt-4 flex items-center gap-1.5 rounded-[12px] px-4 py-2 text-xs font-extrabold"
            >
              <Camera className="h-3.5 w-3.5" />
              Mở buồng chụp ngay
            </button>
          </div>
        ) : isMyWall && freeMoveMode ? (
          /* Interactive Freeform Pinboard Canvas on Own Wall */
          <div
            ref={boardRef}
            className="relative w-full pt-1"
            style={{ minHeight: `${canvasHeight}px` }}
          >
            {wallStrips.map((strip, idx) => {
              const pos = strip.wallPos ?? getDefaultWallPosition(idx);
              const isDraggingThis = draggingId === strip.id;
              const isTaggedFromFriend = strip.ownerId !== activeProfile.id;
              const cardW = getCardWidth(strip);
              return (
                <div
                  key={strip.id}
                  onPointerDown={(e) => handleStripPointerDown(e, strip, idx)}
                  onPointerMove={(e) => handleStripPointerMove(e, strip)}
                  onPointerUp={(e) => handleStripPointerUp(e, strip.id)}
                  onPointerCancel={(e) => handleStripPointerUp(e, strip.id)}
                  style={{
                    left: `${pos.x}px`,
                    top: `${pos.y}px`,
                    width: `${cardW}px`,
                    zIndex: isDraggingThis ? maxZ + 20 : pos.z,
                    transform: `rotate(${isDraggingThis ? 0 : strip.tiltDeg}deg) scale(${
                      isDraggingThis ? 1.035 : 1
                    })`,
                    touchAction: 'none',
                  }}
                  className={`absolute transition-[box-shadow,transform] duration-150 ${
                    isDraggingThis ? 'cursor-grabbing drop-shadow-2xl' : 'cursor-grab'
                  }`}
                >
                  <PhotoStripCard
                    strip={strip}
                    size="wall"
                    disableTilt={true}
                    editableTags={true}
                    onMoveTag={(userId, x, y) => onMoveStripTag(strip.id, userId, x, y)}
                    onClick={() => handleInspect(strip)}
                  />
                  {isTaggedFromFriend && (
                    <div className="pointer-events-none mt-1 flex items-center justify-center">
                      <span className="neo-tag-lime inline-flex items-center gap-1 rounded-full border-[1.4px] border-[#1A1A1A] px-2 py-0.5 text-[9px] font-extrabold shadow-[1.5px_1.5px_0px_#1A1A1A]">
                        <Tag className="h-2.5 w-2.5" />
                        {strip.ownerName} gắn thẻ bạn
                      </span>
                    </div>
                  )}
                </div>
              );
            })}
          </div>
        ) : (
          <div className="grid grid-cols-2 items-start gap-3 pt-1">
            <div className="space-y-4">
              {leftCol.map((strip) => (
                <div
                  key={strip.id}
                  className="mx-auto w-full"
                  style={{ maxWidth: `${getCardWidth(strip)}px` }}
                >
                  <PhotoStripCard
                    strip={strip}
                    size="wall"
                    editableTags={isMyWall}
                    onMoveTag={
                      isMyWall
                        ? (userId, x, y) => onMoveStripTag(strip.id, userId, x, y)
                        : undefined
                    }
                    onClickTaggedFriend={!isMyWall ? onSelectWallUser : undefined}
                    onClick={() => handleInspect(strip)}
                  />
                  {strip.ownerId !== activeProfile.id && (
                    <div className="mt-1.5 flex items-center justify-center">
                      <span className="neo-tag-lime inline-flex items-center gap-1 rounded-full border-[1.4px] border-[#1A1A1A] px-2 py-0.5 text-[9px] font-extrabold shadow-[1.5px_1.5px_0px_#1A1A1A]">
                        <Tag className="h-2.5 w-2.5" />
                        Thẻ từ {strip.ownerName}
                      </span>
                    </div>
                  )}
                </div>
              ))}
            </div>
            <div className="mt-3 space-y-4">
              {rightCol.map((strip) => (
                <div
                  key={strip.id}
                  className="mx-auto w-full"
                  style={{ maxWidth: `${getCardWidth(strip)}px` }}
                >
                  <PhotoStripCard
                    strip={strip}
                    size="wall"
                    editableTags={isMyWall}
                    onMoveTag={
                      isMyWall
                        ? (userId, x, y) => onMoveStripTag(strip.id, userId, x, y)
                        : undefined
                    }
                    onClickTaggedFriend={!isMyWall ? onSelectWallUser : undefined}
                    onClick={() => handleInspect(strip)}
                  />
                  {strip.ownerId !== activeProfile.id && (
                    <div className="mt-1.5 flex items-center justify-center">
                      <span className="neo-tag-lime inline-flex items-center gap-1 rounded-full border-[1.4px] border-[#1A1A1A] px-2 py-0.5 text-[9px] font-extrabold shadow-[1.5px_1.5px_0px_#1A1A1A]">
                        <Tag className="h-2.5 w-2.5" />
                        Thẻ từ {strip.ownerName}
                      </span>
                    </div>
                  )}
                </div>
              ))}
            </div>
          </div>
        )}
      </div>
    </div>
  );
};
