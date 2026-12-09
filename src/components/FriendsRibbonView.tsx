import React, { useMemo, useState } from 'react';
import {
  ArrowUpRight,
  Crown,
  Lock,
  Plus,
  Sparkles,
  Tag,
} from 'lucide-react';
import { PhotoStripCard } from '@/components/PhotoStripCard';
import { getStripOuterWidth } from '@/data/boothPresets';
import { PhotoStrip, UserProfile } from '@/types/booth';

interface FriendsRibbonViewProps {
  currentUser: UserProfile;
  friends: UserProfile[];
  strips: PhotoStrip[];
  onInspectStrip: (strip: PhotoStrip) => void;
  onVisitWall: (userId: string) => void;
  onShootForFriend: (friendId: string) => void;
}

type RibbonFilter = 'all' | 'private';

const RIBBON_PALETTES = [
  {
    main: '#FF5A4A',
    soft: '#FFE5E2',
    edge: '#D93B2C',
    text: '#B9291C',
  },
  {
    main: '#3A639C',
    soft: '#E3ECFA',
    edge: '#254470',
    text: '#1F3A60',
  },
  {
    main: '#2F8B67',
    soft: '#DFF5EC',
    edge: '#1E664A',
    text: '#1B5940',
  },
  {
    main: '#D99626',
    soft: '#FDF1D9',
    edge: '#B07414',
    text: '#8F5D0E',
  },
  {
    main: '#8C54A8',
    soft: '#F1E5F8',
    edge: '#6A3A82',
    text: '#582F6D',
  },
];

function formatShortDate(dateStamp: string): string {
  // '2025.05.14' -> '14.05'
  const parts = dateStamp.split('.');
  if (parts.length === 3) {
    return `${parts[2]}.${parts[1]}`;
  }
  return dateStamp;
}

export const FriendsRibbonView: React.FC<FriendsRibbonViewProps> = ({
  currentUser,
  friends,
  strips,
  onInspectStrip,
  onVisitWall,
  onShootForFriend,
}) => {
  const [filter, setFilter] = useState<RibbonFilter>('all');

  // Build per-friend chronological ribbon rows
  const friendRows = useMemo(() => {
    return friends
      .map((friend, idx) => {
        const palette = RIBBON_PALETTES[idx % RIBBON_PALETTES.length];

        // Strips connected to this friend that currentUser can view:
        // 1) Owned by this friend (visible to all OR explicitly sent to me OR tagging me)
        // 2) Owned by me and specifically sent to this friend OR tagging this friend
        const relatedStrips = strips
          .filter((s) => {
            const isFriendOwner = s.ownerId === friend.id;
            const isMeOwner = s.ownerId === currentUser.id;
            const taggedMe = s.taggedFriends?.some((t) => t.userId === currentUser.id);
            const taggedFriend = s.taggedFriends?.some((t) => t.userId === friend.id);
            const sentToMe = s.recipientIds?.includes(currentUser.id);
            const sentToFriend = s.recipientIds?.includes(friend.id);

            if (isFriendOwner) {
              if (s.visibility === 'selected') {
                return Boolean(sentToMe || taggedMe);
              }
              return true;
            }
            if (isMeOwner && (sentToFriend || taggedFriend)) {
              return true;
            }
            return false;
          })
          .sort((a, b) => b.dateStamp.localeCompare(a.dateStamp));

        const hasPrivateForMe = relatedStrips.some(
          (s) =>
            s.visibility === 'selected' &&
            (s.recipientIds?.includes(currentUser.id) || s.recipientIds?.includes(friend.id))
        );

        return {
          friend,
          palette,
          relatedStrips,
          hasPrivateForMe,
        };
      })
      .filter((row) => {
        if (filter === 'private') return row.hasPrivateForMe;
        return true;
      })
      .sort((a, b) => {
        const aDate = a.relatedStrips[0]?.dateStamp ?? '';
        const bDate = b.relatedStrips[0]?.dateStamp ?? '';
        return bDate.localeCompare(aDate);
      });
  }, [currentUser.id, filter, friends, strips]);

  return (
    <div className="wall-plaster flex h-full flex-col">
      {/* Slim Single-Row Header (Add Friend lives in Top Header to avoid duplication) */}
      <div className="border-b-2 border-[#1A1A1A] bg-[#FCF6EE] px-3 py-2">
        <div className="flex items-center justify-between gap-2">
          <div>
            <h1 className="font-display text-[14px] font-extrabold tracking-tight text-[#1A1A1A]">
              Dây ảnh bạn bè
            </h1>
          </div>

          <div className="flex shrink-0 items-center gap-1 rounded-full border-[1.5px] border-[#1A1A1A] bg-white p-0.5 shadow-[1.5px_1.5px_0px_#1A1A1A]">
            {(
              [
                { id: 'all', label: 'Tất cả' },
                { id: 'private', label: 'Riêng tư' },
              ] as { id: RibbonFilter; label: string }[]
            ).map((item) => (
              <button
                key={item.id}
                type="button"
                onClick={() => setFilter(item.id)}
                className={`rounded-full px-2.5 py-0.5 text-[10px] font-extrabold transition ${
                  filter === item.id
                    ? 'neo-bg-accent ring-[1.3px] ring-[#1A1A1A]'
                    : 'text-zinc-600 hover:text-[#1A1A1A]'
                }`}
              >
                {item.label}
              </button>
            ))}
          </div>
        </div>
      </div>

      {/* Scrollable Per-Friend Horizontal Ribbon Widgets */}
      <div className="no-scrollbar flex-1 space-y-2 overflow-y-auto px-2.5 pb-4 pt-2">
        {friendRows.length === 0 ? (
          <div className="neo-card mt-6 flex flex-col items-center rounded-2xl px-6 py-8 text-center">
            <Sparkles className="mb-2 h-7 w-7 text-[#1A1A1A]" />
            <p className="text-sm font-black text-[#1A1A1A]">Chưa có dây ảnh nào ở mục này</p>
            <p className="mt-1 text-xs text-zinc-600">
              Chụp một dải ảnh mới và chọn gửi riêng cho bạn thân để treo lên dây ruy băng nhé!
            </p>
          </div>
        ) : (
          friendRows.map(({ friend, palette, relatedStrips }) => {
            const latestLabel = relatedStrips[0]?.createdAtLabel ?? 'Chưa có ảnh mới';
            return (
              <section
                key={friend.id}
                className="neo-card overflow-hidden rounded-2xl"
              >
                {/* Widget Header: Friend Avatar + Quick Actions */}
                <div className="flex items-center justify-between gap-2 border-b-[1.4px] border-[#1A1A1A]/15 bg-[#FCF6EE] px-2.5 py-1.5">
                  <button
                    type="button"
                    onClick={() => onVisitWall(friend.id)}
                    className="flex min-w-0 flex-1 items-center gap-1.5 text-left"
                  >
                    <div className="relative shrink-0">
                      <img
                        src={friend.avatar}
                        alt={friend.name}
                        className="h-7.5 w-7.5 rounded-full border-[1.6px] border-[#1A1A1A] object-cover shadow-[1.5px_1.5px_0px_#1A1A1A]"
                      />
                      {friend.isVip && (
                      <span className="neo-bg-accent absolute -bottom-0.5 -right-0.5 flex h-3.5 w-3.5 items-center justify-center rounded-full border border-[#1A1A1A]">
                          <Crown className="h-2 w-2" />
                        </span>
                      )}
                    </div>

                    <div className="min-w-0">
                      <div className="flex items-center gap-1">
                        <h2 className="truncate text-[11.5px] font-black leading-tight text-[#1A1A1A]">
                          {friend.name}
                        </h2>
                        <span className="neo-tag-lime rounded-full border border-[#1A1A1A] px-1.5 py-[0.5px] font-mono text-[7.5px] font-black">
                          @{friend.username}
                        </span>
                      </div>
                      <p className="truncate text-[9.5px] font-semibold leading-tight text-zinc-600">
                        {relatedStrips.length} ảnh · {latestLabel}
                      </p>
                    </div>
                  </button>

                  <button
                    type="button"
                    onClick={() => onVisitWall(friend.id)}
                  className="neo-btn-sm neo-bg-accent-2 flex h-6.5 w-6.5 shrink-0 items-center justify-center rounded-full"
                    title={`Xem tường của ${friend.name}`}
                  >
                    <ArrowUpRight className="h-3.5 w-3.5" />
                  </button>
                </div>

                {/* Horizontal Timeline Ribbon Rail with Hanging Photo Strips */}
                <div className="relative bg-[#FAF3EB] pb-2 pt-0.5">
                  <div className="no-scrollbar flex items-start overflow-x-auto px-2 pt-0.5">
                    {/* Ribbon Bow Anchor Node on Left */}
                    <div className="relative flex shrink-0 flex-col items-center pr-1 pt-[11px]">
                      <div
                        className="relative z-10 flex h-4 w-4 items-center justify-center rounded-full border-[1.5px] border-[#1A1A1A] shadow-[1px_1px_0px_#1A1A1A]"
                        style={{ backgroundColor: palette.main }}
                      >
                        <span className="h-1 w-1 rounded-full bg-white" />
                      </div>
                    </div>

                    {relatedStrips.map((strip, sIdx) => {
                      const isPrivate = strip.visibility === 'selected';
                      const taggedMe = strip.taggedFriends?.some(
                        (t) => t.userId === currentUser.id
                      );
                      const tilt = sIdx % 2 === 0 ? -1.4 : 1.4;
                      const outerWidth = getStripOuterWidth(
                        strip.layout,
                        strip.orientation ?? 'portrait',
                        Boolean(strip.isVideoClip),
                        'ribbon'
                      );
                      return (
                        <div
                          key={strip.id}
                          className="relative flex shrink-0 items-start"
                        >
                          {/* Flowing Satin Ribbon Segment connecting previous item to this strip */}
                          <div className="relative -mx-1.5 mt-[8px] w-4.5 shrink-0">
                            <svg
                              viewBox="0 0 60 28"
                              className="h-4.5 w-full overflow-visible"
                              preserveAspectRatio="none"
                            >
                              <path
                                d="M 0 15.5 Q 30 26.5 60 15.5"
                                fill="none"
                                stroke="#1A1A1A"
                                strokeWidth="5.4"
                                strokeLinecap="round"
                              />
                              <path
                                d="M 0 14 Q 30 25 60 14"
                                fill="none"
                                stroke={palette.main}
                                strokeWidth="4"
                                strokeLinecap="round"
                              />
                              <path
                                d="M 0 14 Q 30 25 60 14"
                                fill="none"
                                stroke="rgba(255,255,255,0.45)"
                                strokeWidth="1"
                                strokeDasharray="3 3"
                              />
                            </svg>
                          </div>

                          {/* Hanging Strip Node on the Ribbon */}
                          <div
                            className="relative flex shrink-0 flex-col items-center"
                            style={{ width: `${Math.max(outerWidth, 46)}px` }}
                          >
                            {/* Continuous Ribbon Passing Behind the Clip */}
                            <svg
                              viewBox="0 0 120 26"
                              className="pointer-events-none absolute left-0 right-0 top-[8px] h-4.5 w-full"
                              preserveAspectRatio="none"
                            >
                              <path
                                d="M 0 14.5 Q 60 7.5 120 14.5"
                                fill="none"
                                stroke="#1A1A1A"
                                strokeWidth="5.4"
                              />
                              <path
                                d="M 0 13 Q 60 6 120 13"
                                fill="none"
                                stroke={palette.main}
                                strokeWidth="4"
                              />
                              <path
                                d="M 0 13 Q 60 6 120 13"
                                fill="none"
                                stroke="rgba(255,255,255,0.45)"
                                strokeWidth="1"
                                strokeDasharray="3 3"
                              />
                            </svg>

                            {/* Date Milestone Tag Pinned on Ribbon */}
                            <div className="relative z-10 mb-0.5 flex items-center gap-0.5 rounded-full border border-[#1A1A1A] bg-white px-1.5 py-[0.5px] font-mono text-[7px] font-black text-[#1A1A1A] shadow-[1px_1px_0px_#1A1A1A]">
                              <span
                                className="h-1 w-1 rounded-full"
                                style={{ backgroundColor: palette.main }}
                              />
                              {formatShortDate(strip.dateStamp)}
                            </div>

                            {/* Mini Wooden/Metal Clip holding the strip to the ribbon */}
                            <div className="relative z-20 -mb-1 flex flex-col items-center">
                              <div className="h-2.5 w-2 rounded-[2px] border border-[#1A1A1A] bg-[#E8C58E] shadow-[1px_1px_0px_#1A1A1A]" />
                            </div>

                            {/* Miniature Photobooth Strip */}
                            <div
                              className="relative z-10 transition-transform duration-200 hover:-translate-y-0.5"
                              style={{ width: `${outerWidth}px`, transform: `rotate(${tilt}deg)` }}
                            >
                              <PhotoStripCard
                                strip={strip}
                                size="ribbon"
                                showPin={false}
                                disableTilt={true}
                                onClick={() => onInspectStrip(strip)}
                              />
                            </div>

                            {/* Subtle Context Micro-pills below strip */}
                            {(isPrivate || taggedMe) && (
                              <div className="mt-0.5 flex items-center justify-center gap-0.5">
                                {isPrivate && (
                                  <span className="neo-bg-accent-2 inline-flex items-center gap-0.5 rounded-full border border-[#1A1A1A] px-1 py-[0.5px] font-mono text-[6.5px] font-bold shadow-[1px_1px_0px_#1A1A1A]">
                                    <Lock className="h-2 w-2" />
                                    Riêng
                                  </span>
                                )}
                                {taggedMe && (
                                  <span className="neo-tag-lime inline-flex items-center gap-0.5 rounded-full border border-[#1A1A1A] px-1 py-[0.5px] font-mono text-[6.5px] font-bold shadow-[1px_1px_0px_#1A1A1A]">
                                    <Tag className="h-2 w-2" />
                                    Bạn
                                  </span>
                                )}
                              </div>
                            )}
                          </div>
                        </div>
                      );
                    })}

                    {/* Tail Ribbon + Quick Add Strip to this Friend's Ribbon */}
                    <div className="relative flex shrink-0 items-start pr-1.5">
                      <div className="relative -mx-1.5 mt-[8px] w-4.5 shrink-0">
                        <svg
                          viewBox="0 0 60 28"
                          className="h-4.5 w-full overflow-visible"
                          preserveAspectRatio="none"
                        >
                          <path
                            d="M 0 14 Q 30 24 60 14"
                            fill="none"
                            stroke={palette.main}
                            strokeWidth="3.5"
                            strokeDasharray="4 4"
                            strokeLinecap="round"
                            opacity="0.65"
                          />
                        </svg>
                      </div>

                      <button
                        type="button"
                        onClick={() => onShootForFriend(friend.id)}
                        className="mt-3.5 flex h-[112px] w-[54px] flex-col items-center justify-center gap-1 rounded-xl border-[1.8px] border-dashed border-[#1A1A1A] bg-white px-1 text-center transition hover:bg-[#FCF6EE] active:scale-95"
                        title={`Nối thêm ảnh cùng ${friend.name}`}
                      >
                        <span className="neo-bg-accent flex h-6 w-6 items-center justify-center rounded-full border-[1.5px] border-[#1A1A1A] shadow-[1.5px_1.5px_0px_#1A1A1A]">
                          <Plus className="h-3 w-3" />
                        </span>
                        <span className="text-[8px] font-extrabold leading-tight text-[#1A1A1A]">
                          Thêm
                        </span>
                      </button>
                    </div>
                  </div>
                </div>
              </section>
            );
          })
        )}
      </div>
    </div>
  );
};
