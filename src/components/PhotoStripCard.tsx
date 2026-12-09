import React, { useEffect, useRef, useState } from 'react';
import { Film, Lock, Play, Sparkles, Users } from 'lucide-react';
import { getEffectiveLayout, getFilterPreset, getFramePreset } from '@/data/boothPresets';
import { PhotoStrip, PinHardwareId } from '@/types/booth';

interface PhotoStripCardProps {
  strip: PhotoStrip;
  size?: 'ribbon' | 'wall' | 'preview' | 'inspect';
  playBts?: boolean;
  forceStatic?: boolean;
  showPin?: boolean;
  showOwnerBadge?: boolean;
  disableTilt?: boolean;
  editableTags?: boolean;
  onMoveTag?: (userId: string, x: number, y: number) => void;
  onClickTaggedFriend?: (userId: string) => void;
  onClick?: () => void;
  className?: string;
}

export const PinHardware: React.FC<{ pin: PinHardwareId; compact?: boolean }> = ({
  pin,
  compact = false,
}) => {
  const scale = compact ? 'scale-90' : 'scale-100';

  if (pin === 'washi-cream') {
    return (
      <div
        className={`pointer-events-none absolute -top-2.5 left-1/2 z-20 -translate-x-1/2 -rotate-2 ${scale}`}
      >
        <div className="h-4.5 w-13 rounded-[3px] border-[1.4px] border-[#1A1A1A] bg-[#F5E6C8] shadow-[1.5px_1.5px_0px_#1A1A1A]" />
      </div>
    );
  }

  if (pin === 'washi-coral') {
    return (
      <div
        className={`pointer-events-none absolute -top-2.5 left-1/2 z-20 -translate-x-1/2 rotate-2 ${scale}`}
      >
        <div className="h-4.5 w-13 rounded-[3px] border-[1.4px] border-[#1A1A1A] bg-[#FF6B5B] shadow-[1.5px_1.5px_0px_#1A1A1A]" />
      </div>
    );
  }

  if (pin === 'binder-clip') {
    return (
      <div className={`pointer-events-none absolute -top-3.5 left-1/2 z-20 -translate-x-1/2 ${scale}`}>
        <div className="flex flex-col items-center">
          <div className="h-3 w-4 rounded-t-full border-2 border-[#1A1A1A] bg-transparent" />
          <div className="-mt-1 h-3 w-7 rounded-[3px] border-[1.5px] border-[#1A1A1A] bg-[#1A1A1A] shadow-[1.5px_1.5px_0px_rgba(26,26,26,0.35)]" />
        </div>
      </div>
    );
  }

  if (pin === 'push-pin') {
    return (
      <div className={`pointer-events-none absolute -top-2 left-1/2 z-20 -translate-x-1/2 ${scale}`}>
        <div className="flex h-4.5 w-4.5 items-center justify-center rounded-full border-[1.6px] border-[#1A1A1A] bg-[#FF5447] shadow-[1.5px_1.5px_0px_#1A1A1A]">
          <div className="h-1.5 w-1.5 rounded-full bg-white/80" />
        </div>
      </div>
    );
  }

  if (pin === 'vip-pearl') {
    return (
      <div className={`pointer-events-none absolute -top-2.5 left-1/2 z-20 -translate-x-1/2 ${scale}`}>
        <div className="h-4.5 w-4.5 rounded-full border-[1.6px] border-[#1A1A1A] bg-gradient-to-br from-white via-[#FFF2C9] to-[#F3B63A] shadow-[1.5px_1.5px_0px_#1A1A1A]" />
      </div>
    );
  }

  // vip-film-tape
  return (
    <div
      className={`pointer-events-none absolute -top-2.5 left-1/2 z-20 -translate-x-1/2 -rotate-1 ${scale}`}
    >
      <div className="flex h-5 w-16 items-center justify-between rounded-[3px] border-[1.4px] border-[#1A1A1A] bg-[#1A1A1A] px-1.5 shadow-[1.5px_1.5px_0px_rgba(26,26,26,0.35)]">
        <span className="h-1.5 w-1.5 rounded-[1px] bg-[#FFE135]" />
        <span className="font-mono text-[7px] font-bold tracking-widest text-[#FFE135]">35MM</span>
        <span className="h-1.5 w-1.5 rounded-[1px] bg-[#FFE135]" />
      </div>
    </div>
  );
};

export const PhotoStripCard: React.FC<PhotoStripCardProps> = ({
  strip,
  size = 'wall',
  playBts = false,
  forceStatic = false,
  showPin = true,
  showOwnerBadge = false,
  disableTilt = false,
  editableTags = false,
  onMoveTag,
  onClickTaggedFriend,
  onClick,
  className = '',
}) => {
  const isLandscape = strip.orientation === 'landscape';
  const layout = getEffectiveLayout(strip.layout, strip.orientation ?? 'portrait');
  const frame = getFramePreset(strip.frame);
  const filter = getFilterPreset(strip.filter);

  const cardRef = useRef<HTMLDivElement | null>(null);
  const [btsIndex, setBtsIndex] = useState(0);
  const [draggingTagId, setDraggingTagId] = useState<string | null>(null);
  const tagMovedRef = useRef(false);

  const shouldPlayLiveVideo = !forceStatic && (playBts || Boolean(strip.isVideoClip));

  useEffect(() => {
    if (!shouldPlayLiveVideo || strip.recordedVideoUrl) return;
    const frames = strip.btsFrames.length > 0 ? strip.btsFrames : strip.photos;
    if (frames.length <= 1) return;
    const timer = window.setInterval(() => {
      setBtsIndex((prev) => (prev + 1) % frames.length);
    }, playBts ? 440 : 720);
    return () => window.clearInterval(timer);
  }, [playBts, shouldPlayLiveVideo, strip.btsFrames, strip.photos, strip.recordedVideoUrl]);

  const isRibbon = size === 'ribbon';
  const isWall = size === 'wall';
  const isChecker = strip.frame === 'diner-checker';
  const isSlenderRibbon = isRibbon && !isLandscape && strip.layout === '1x4' && !shouldPlayLiveVideo;
  const padClass = isRibbon
    ? isSlenderRibbon
      ? 'p-[2.5px] pb-1'
      : 'p-1 pb-1.5'
    : isWall
      ? 'p-1.5 pb-2'
      : size === 'preview'
        ? 'p-2 pb-3.5'
        : 'p-3 pb-4.5';
  const gapClass = isRibbon ? 'gap-[2px]' : isWall ? 'gap-1' : 'gap-1.5';

  const fontClass =
    strip.captionFont === 'hand'
      ? isRibbon
        ? 'font-hand text-[9.5px] leading-tight'
        : isWall
          ? 'font-hand text-[12px] leading-tight'
          : 'font-hand text-[14px] leading-tight'
      : strip.captionFont === 'mono'
        ? isRibbon
          ? 'font-mono text-[7.5px] tracking-tight'
          : isWall
            ? 'font-mono text-[9px] tracking-tight'
            : 'font-mono text-[10px] tracking-tight'
        : isRibbon
          ? 'font-sans text-[8px] font-semibold'
          : isWall
            ? 'font-sans text-[10px] font-semibold'
            : 'font-sans text-[11px] font-semibold';

  const photosToShow = strip.photos.slice(0, layout.shotCount);
  const btsFrames = strip.btsFrames.length > 0 ? strip.btsFrames : strip.photos;
  const taggedFriends = strip.taggedFriends ?? [];

  const handleTagPointerDown = (
    e: React.PointerEvent<HTMLDivElement>,
    userId: string
  ) => {
    if (!editableTags || !onMoveTag) return;
    e.stopPropagation();
    e.preventDefault();
    tagMovedRef.current = false;
    setDraggingTagId(userId);
    e.currentTarget.setPointerCapture(e.pointerId);
  };

  const handleTagPointerMove = (
    e: React.PointerEvent<HTMLDivElement>,
    userId: string
  ) => {
    if (draggingTagId !== userId || !editableTags || !onMoveTag || !cardRef.current) return;
    e.stopPropagation();
    const rect = cardRef.current.getBoundingClientRect();
    if (rect.width === 0 || rect.height === 0) return;
    tagMovedRef.current = true;
    const pctX = Math.max(10, Math.min(90, ((e.clientX - rect.left) / rect.width) * 100));
    const pctY = Math.max(10, Math.min(90, ((e.clientY - rect.top) / rect.height) * 100));
    onMoveTag(userId, Math.round(pctX * 10) / 10, Math.round(pctY * 10) / 10);
  };

  const handleTagPointerUp = (
    e: React.PointerEvent<HTMLDivElement>,
    userId: string
  ) => {
    if (draggingTagId !== userId) return;
    e.stopPropagation();
    setDraggingTagId(null);
    if (e.currentTarget.hasPointerCapture(e.pointerId)) {
      e.currentTarget.releasePointerCapture(e.pointerId);
    }
  };

  const innerContent = (
    <div
      className={`relative overflow-hidden rounded-[6px] ${
        isChecker ? (isRibbon ? 'bg-white p-1' : 'bg-white p-1.5') : ''
      }`}
    >
      {/* Film 35mm Sprocket Columns */}
      {frame.hasSprockets && !isRibbon && !isLandscape && (
        <>
          <div className="pointer-events-none absolute inset-y-1 left-0.5 flex flex-col justify-between py-1">
            {Array.from({ length: 7 }).map((_, i) => (
              <span key={i} className="h-2 w-1.5 rounded-[1px] bg-[#FAF3E6]/90" />
            ))}
          </div>
          <div className="pointer-events-none absolute inset-y-1 right-0.5 flex flex-col justify-between py-1">
            {Array.from({ length: 7 }).map((_, i) => (
              <span key={i} className="h-2 w-1.5 rounded-[1px] bg-[#FAF3E6]/90" />
            ))}
          </div>
        </>
      )}
      {/* Horizontal 35mm Film Sprockets for Landscape Strips */}
      {frame.hasSprockets && !isRibbon && isLandscape && (
        <>
          <div className="pointer-events-none absolute inset-x-1 top-0.5 flex justify-between px-1">
            {Array.from({ length: 9 }).map((_, i) => (
              <span key={i} className="h-1.5 w-2 rounded-[1px] bg-[#FAF3E6]/90" />
            ))}
          </div>
          <div className="pointer-events-none absolute inset-x-1 bottom-0.5 flex justify-between px-1">
            {Array.from({ length: 9 }).map((_, i) => (
              <span key={i} className="h-1.5 w-2 rounded-[1px] bg-[#FAF3E6]/90" />
            ))}
          </div>
        </>
      )}

      <div
        className={
          frame.hasSprockets && !isRibbon ? (isLandscape ? 'py-2.5' : 'px-3') : ''
        }
      >
        {shouldPlayLiveVideo ? (
          <div className="relative w-full overflow-hidden rounded-[4px] bg-[#18181B]">
            {strip.recordedVideoUrl ? (
              <video
                src={strip.recordedVideoUrl}
                autoPlay
                loop
                muted
                playsInline
                className="block h-auto w-full"
                style={{ filter: filter.cssFilter }}
              />
            ) : (
              <div className="relative w-full overflow-hidden">
                <img
                  key={`${strip.id}-vframe-${btsIndex % btsFrames.length}`}
                  src={btsFrames[btsIndex % btsFrames.length]}
                  alt="Live Booth Video"
                  className="animate-live-reel block h-auto w-full"
                  style={{ filter: filter.cssFilter }}
                />
                {/* Subtle scanline / motion shimmer */}
                <div className="pointer-events-none absolute inset-0 bg-gradient-to-t from-black/25 via-transparent to-black/10" />
              </div>
            )}
            <div
              className={`neo-bg-accent absolute left-1.5 top-1.5 flex items-center gap-1 rounded-full border border-[#1A1A1A] font-mono font-bold shadow-[1.5px_1.5px_0px_#1A1A1A] ${
                isRibbon ? 'px-1.5 py-0.5 text-[7px]' : 'px-2 py-0.5 text-[9px]'
              }`}
            >
              <span className="h-1.5 w-1.5 animate-pulse rounded-full bg-[#1A1A1A]" />
              {playBts ? 'BTS LIVE' : 'VIDEO'}
            </div>
            {/* Mini animated reel progress bar */}
            {!strip.recordedVideoUrl && btsFrames.length > 1 && (
              <div className="absolute inset-x-1.5 bottom-1.5 flex gap-0.5">
                {btsFrames.map((_, idx) => (
                  <span
                    key={idx}
                    className={`h-[2.5px] flex-1 rounded-full transition-colors duration-200 ${
                      idx === btsIndex % btsFrames.length ? 'bg-white' : 'bg-white/35'
                    }`}
                  />
                ))}
              </div>
            )}
          </div>
        ) : (
          <div
            className={`grid items-start ${gapClass}`}
            style={{
              gridTemplateColumns: `repeat(${layout.cols}, minmax(0, 1fr))`,
            }}
          >
            {photosToShow.map((src, idx) => (
              <div
                key={`${strip.id}-img-${idx}`}
                className={`relative overflow-hidden ${isRibbon ? 'rounded-[2px]' : 'rounded-[3px]'}`}
              >
                <img
                  src={src}
                  alt={`${strip.caption || 'Photobooth'} #${idx + 1}`}
                  loading="lazy"
                  className="block h-auto w-full"
                  style={{ filter: filter.cssFilter }}
                />
                {/* Subtle glossy sheen on photos */}
                {!isRibbon && (
                  <div className="pointer-events-none absolute inset-0 bg-gradient-to-tr from-black/5 via-transparent to-white/10" />
                )}
              </div>
            ))}
          </div>
        )}

        {/* Strip footer: Caption + LED date stamp */}
        <div
          className={`${isRibbon ? 'mt-1' : isWall ? 'mt-1.5' : 'mt-2.5'} text-center ${
            isChecker ? 'pb-0.5' : ''
          }`}
        >
          {strip.caption && !isRibbon && (
            <p
              className={`${isWall ? 'line-clamp-1' : 'line-clamp-2'} ${fontClass} ${
                isChecker ? 'text-zinc-900' : frame.textClass
              }`}
            >
              {strip.caption}
            </p>
          )}
          {isRibbon && (
            <p
              className={`truncate font-mono text-[7px] font-semibold tracking-wider uppercase ${
                isChecker ? 'text-zinc-500' : frame.subTextClass
              }`}
            >
              {layout.shortLabel}
            </p>
          )}
          {strip.showDateStamp && !isRibbon && (
            <p
              className={`mt-0.5 font-mono ${
                isWall ? 'text-[7.5px] tracking-[0.1em]' : 'text-[8.5px] tracking-[0.14em]'
              } font-semibold uppercase ${
                isChecker ? 'text-zinc-500' : frame.subTextClass
              }`}
            >
              {strip.dateStamp} · {strip.locationStamp}
            </p>
          )}
        </div>
      </div>
    </div>
  );

  return (
    <div
      onClick={onClick}
      role={onClick ? 'button' : undefined}
      tabIndex={onClick ? 0 : undefined}
      onKeyDown={
        onClick
          ? (e) => {
              if (e.key === 'Enter' || e.key === ' ') {
                e.preventDefault();
                onClick();
              }
            }
          : undefined
      }
      className={`group relative select-none transition-transform duration-300 ${
        onClick ? 'cursor-pointer hover:-translate-y-1 hover:scale-[1.015] active:scale-[0.985]' : ''
      } ${className}`}
      style={isWall && !disableTilt ? { transform: `rotate(${strip.tiltDeg}deg)` } : undefined}
    >
      {showPin && <PinHardware pin={strip.pin} compact={isWall || isRibbon} />}

      <div
        ref={cardRef}
        className={`relative rounded-[10px] border-[#1A1A1A] ${
          isRibbon
            ? 'border-[1.4px] shadow-[2px_2px_0px_#1A1A1A]'
            : 'border-[1.8px] shadow-[3.5px_3.5px_0px_#1A1A1A]'
        } ${padClass} ${frame.bgClass}`}
      >
        {innerContent}

        {/* Floating Tagged Friend Mini Avatars (VIP Feature — visible on all walls, draggable on own wall/preview) */}
        {taggedFriends.map((tag) => {
          const isDraggingThis = draggingTagId === tag.userId;
          const avatarSizeClass = isRibbon
            ? isSlenderRibbon
              ? 'h-3.5 w-3.5'
              : 'h-4 w-4'
            : isWall
              ? taggedFriends.length >= 4
                ? 'h-5 w-5'
                : 'h-5.5 w-5.5'
              : 'h-7 w-7';
          return (
            <div
              key={tag.userId}
              onPointerDown={(e) => handleTagPointerDown(e, tag.userId)}
              onPointerMove={(e) => handleTagPointerMove(e, tag.userId)}
              onPointerUp={(e) => handleTagPointerUp(e, tag.userId)}
              onPointerCancel={(e) => handleTagPointerUp(e, tag.userId)}
              onClick={(e) => {
                e.stopPropagation();
                if (tagMovedRef.current) {
                  tagMovedRef.current = false;
                  return;
                }
                if (!editableTags && onClickTaggedFriend) {
                  onClickTaggedFriend(tag.userId);
                }
              }}
              style={{
                left: `${tag.x}%`,
                top: `${tag.y}%`,
                transform: `translate(-50%, -50%) scale(${isDraggingThis ? 1.18 : 1})`,
                touchAction: editableTags ? 'none' : 'auto',
              }}
              title={
                editableTags
                  ? `Kéo để di chuyển avatar của ${tag.name}`
                  : `Gắn thẻ: ${tag.name} (@${tag.username})`
              }
              className={`group/tag absolute z-30 flex flex-col items-center transition-transform ${
                editableTags
                  ? 'cursor-grab active:cursor-grabbing'
                  : onClickTaggedFriend
                    ? 'cursor-pointer hover:scale-110'
                    : ''
              }`}
            >
              <div
                className={`relative overflow-hidden rounded-full border-[1.6px] border-[#1A1A1A] bg-white shadow-[1.5px_1.5px_0px_#1A1A1A] ${avatarSizeClass} ${
                  isDraggingThis ? 'ring-2 ring-[#1A1A1A] ring-offset-1' : ''
                }`}
              >
                <img
                  src={tag.avatar}
                  alt={tag.name}
                  draggable={false}
                  className="h-full w-full object-cover"
                />
              </div>
              {!isRibbon && (
                <span
                  className={`neo-tag-lime mt-0.5 rounded-full border border-[#1A1A1A] px-1.5 py-[0.5px] text-[8px] font-extrabold whitespace-nowrap shadow-[1px_1px_0px_#1A1A1A] transition-opacity ${
                    isDraggingThis
                      ? 'opacity-100'
                      : editableTags
                        ? 'opacity-95'
                        : 'opacity-0 group-hover/tag:opacity-100'
                  }`}
                >
                  {tag.name.split(' ').slice(-1)[0]}
                </span>
              )}
            </div>
          );
        })}

        {/* Micro badges on wall cards */}
        {isWall && (
          <div className="pointer-events-none absolute right-2 top-2 flex flex-col items-end gap-1">
            {!strip.isVideoClip && (strip.btsFrames.length > 1 || strip.recordedVideoUrl) && (
              <span className="neo-bg-accent flex items-center gap-0.5 rounded-full border-[1.3px] border-[#1A1A1A] px-1.5 py-[1px] font-mono text-[7.5px] font-bold shadow-[1.5px_1.5px_0px_#1A1A1A]">
                <Play className="h-2 w-2 fill-current" />
                BTS
              </span>
            )}
            {strip.visibility === 'selected' && (
              <span className="neo-bg-accent-2 flex items-center gap-0.5 rounded-full border-[1.3px] border-[#1A1A1A] px-1.5 py-[1px] font-mono text-[7.5px] font-bold shadow-[1.5px_1.5px_0px_#1A1A1A]">
                <Lock className="h-2 w-2" />
                RIÊNG
              </span>
            )}
            {strip.isCollab && (
              <span className="flex items-center gap-0.5 rounded-full border-[1.3px] border-[#1A1A1A] bg-[#FF6B5B] px-1.5 py-[1px] font-mono text-[7.5px] font-bold text-[#1A1A1A] shadow-[1.5px_1.5px_0px_#1A1A1A]">
                <Users className="h-2 w-2" />
                2+2
              </span>
            )}
            {strip.isVipExport && (
              <span className="neo-tag-lime flex items-center gap-0.5 rounded-full border-[1.3px] border-[#1A1A1A] px-1.5 py-[1px] font-mono text-[7.5px] font-bold shadow-[1.5px_1.5px_0px_#1A1A1A]">
                <Sparkles className="h-2 w-2" />
                VIP
              </span>
            )}
          </div>
        )}
      </div>

      {/* Optional owner tag for Group Boards */}
      {showOwnerBadge && (
        <div className="mt-1.5 flex items-center justify-between px-1">
          <div className="flex items-center gap-1.5">
            <img
              src={strip.ownerAvatar}
              alt={strip.ownerName}
              className="h-4.5 w-4.5 rounded-full object-cover ring-1 ring-black/10"
            />
            <span className="truncate text-[11px] font-semibold text-zinc-700">
              {strip.ownerName}
            </span>
          </div>
          <span className="flex items-center gap-0.5 font-mono text-[9px] text-zinc-400">
            <Film className="h-2.5 w-2.5" />
            {layout.shortLabel}
          </span>
        </div>
      )}
    </div>
  );
};
