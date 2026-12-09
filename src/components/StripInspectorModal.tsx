import React, { useState } from 'react';
import {
  Camera,
  Download,
  Film,
  Flame,
  Globe,
  Heart,
  Lock,
  Play,
  RotateCw,
  Send,
  Sparkles,
  Star,
  Tag,
  Video,
  X,
} from 'lucide-react';
import { PhotoStripCard } from '@/components/PhotoStripCard';
import {
  getEffectiveLayout,
  getFilterPreset,
  getFramePreset,
  getStripOuterWidth,
} from '@/data/boothPresets';
import { PhotoStrip, ReactionType } from '@/types/booth';
import { exportBtsVideoClip, exportStripAsPng } from '@/utils/stripExporter';

interface StripInspectorModalProps {
  strip: PhotoStrip;
  isVipUser: boolean;
  onClose: () => void;
  onToggleReaction: (stripId: string, type: ReactionType) => void;
  onAddNote: (stripId: string, text: string) => void;
  onVisitWall?: (userId: string) => void;
}

const REACTION_META: { type: ReactionType; label: string; icon: React.ComponentType<{ className?: string }> }[] = [
  { type: 'heart', label: 'Yêu thích', icon: Heart },
  { type: 'sparkle', label: 'Xinh xỉu', icon: Sparkles },
  { type: 'flame', label: 'Cháy', icon: Flame },
  { type: 'star', label: 'Đỉnh', icon: Star },
  { type: 'camera', label: 'Pose đẹp', icon: Camera },
];

export const StripInspectorModal: React.FC<StripInspectorModalProps> = ({
  strip,
  isVipUser,
  onClose,
  onToggleReaction,
  onAddNote,
  onVisitWall,
}) => {
  const [isFlipped, setIsFlipped] = useState(false);
  const [playBts, setPlayBts] = useState(false);
  const [forceStatic, setForceStatic] = useState(false);
  const [noteInput, setNoteInput] = useState('');
  const [exportStatus, setExportStatus] = useState<string | null>(null);

  const inspectOuterWidth = getStripOuterWidth(
    strip.layout,
    strip.orientation ?? 'portrait',
    Boolean(strip.isVideoClip),
    'inspect'
  );
  const layout = getEffectiveLayout(strip.layout, strip.orientation ?? 'portrait');
  const frame = getFramePreset(strip.frame);
  const filter = getFilterPreset(strip.filter);
  const taggedFriends = strip.taggedFriends ?? [];
  const isLivePlaying = !forceStatic && (playBts || Boolean(strip.isVideoClip));

  const handleDownloadPng = async () => {
    setExportStatus('Đang xuất ảnh PNG...');
    await exportStripAsPng(strip, isVipUser);
    setExportStatus(isVipUser ? 'Đã lưu ảnh 4K (Không watermark)!' : 'Đã lưu dải ảnh PNG về máy!');
    setTimeout(() => setExportStatus(null), 2600);
  };

  const handleDownloadVideo = async () => {
    setExportStatus('Đang kết xuất video BTS...');
    const ok = await exportBtsVideoClip(strip);
    setExportStatus(ok ? 'Đã lưu video BTS (.webm) về máy!' : 'Trình duyệt không hỗ trợ xuất video.');
    setTimeout(() => setExportStatus(null), 2800);
  };

  const handleNoteSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!noteInput.trim()) return;
    onAddNote(strip.id, noteInput.trim());
    setNoteInput('');
    setIsFlipped(true);
  };

  return (
    <div className="absolute inset-0 z-50 flex flex-col bg-[#FAF3EB] text-[#1A1A1A]">
      {/* Header */}
      <div className="flex shrink-0 items-center justify-between gap-2 border-b-2 border-[#1A1A1A] bg-[#FCF6EE] px-4 py-2.5">
        <button
          type="button"
          onClick={() => {
            if (onVisitWall) {
              onVisitWall(strip.ownerId);
              onClose();
            }
          }}
          className="flex items-center gap-2.5 text-left"
        >
          <img
            src={strip.ownerAvatar}
            alt={strip.ownerName}
            className="neo-card-sm h-9 w-9 shrink-0 rounded-full object-cover"
          />
          <div>
            <div className="flex items-center gap-1.5">
              <span className="text-sm font-bold leading-none">{strip.ownerName}</span>
              {strip.isCollab && strip.collabPartnerName && (
                <span className="neo-tag-lime rounded-full border border-[#1A1A1A] px-1.5 py-0.5 font-mono text-[9px] font-bold">
                  × {strip.collabPartnerName}
                </span>
              )}
            </div>
            <p className="mt-0.5 text-[11px] text-zinc-600">
              @{strip.ownerUsername} · {strip.createdAtLabel}
            </p>
          </div>
        </button>

        <button
          type="button"
          onClick={onClose}
          className="neo-btn-sm flex h-9 w-9 shrink-0 items-center justify-center rounded-full bg-white"
          aria-label="Đóng"
        >
          <X className="h-5 w-5" />
        </button>
      </div>

      {/* Center Display with 3D Flip */}
      <div className="wall-plaster no-scrollbar min-h-0 flex-1 overflow-y-auto px-5 py-3">
        <div
          className="mx-auto flex w-full flex-col items-center"
          style={{ maxWidth: `${Math.max(inspectOuterWidth, 240)}px` }}
        >
          {/* Mode Toggle Pills */}
          <div className="mb-3 flex items-center gap-2">
            <button
              type="button"
              onClick={() => {
                setIsFlipped(false);
                if (strip.isVideoClip) {
                  setForceStatic((s) => !s);
                } else {
                  setPlayBts((p) => !p);
                }
              }}
              className={`neo-btn-sm flex items-center gap-1.5 rounded-full px-3 py-1.5 text-xs font-extrabold ${
                isLivePlaying && !isFlipped ? 'neo-tag-lime' : 'neo-bg-accent-2'
              }`}
            >
              <Play className="h-3.5 w-3.5 fill-current" />
              {strip.isVideoClip
                ? !forceStatic && !isFlipped
                  ? 'Đang chạy Video'
                  : 'Xem Video'
                : playBts && !isFlipped
                  ? 'Đang phát BTS'
                  : 'Xem Video BTS'}
            </button>
            <button
              type="button"
              onClick={() => setIsFlipped((f) => !f)}
              aria-pressed={isFlipped}
              className={`neo-btn-sm flex items-center gap-1.5 rounded-full px-3 py-1.5 text-xs font-extrabold ${
                isFlipped ? 'neo-bg-accent' : 'bg-white'
              }`}
            >
              <RotateCw className="h-3.5 w-3.5" />
              {isFlipped ? 'Mặt trước ảnh' : `Mặt sau (${strip.notes.length})`}
            </button>
          </div>

          {/* 3D Flippable Strip */}
          <div
            className="perspective-1000 mx-auto w-full"
            style={{ maxWidth: `${inspectOuterWidth}px` }}
          >
            <div
              className={`preserve-3d relative transition-transform duration-500 ${
                isFlipped ? 'rotate-y-180' : ''
              }`}
            >
              {/* Front Side */}
              <div className="backface-hidden">
                <PhotoStripCard
                  strip={strip}
                  size="inspect"
                  playBts={playBts}
                  forceStatic={forceStatic}
                  showPin={false}
                  onClickTaggedFriend={
                    onVisitWall
                      ? (uid) => {
                          onVisitWall(uid);
                          onClose();
                        }
                      : undefined
                  }
                />
              </div>

              {/* Back Side — Physical Photo Paper Reverse with Handwritten Notes */}
              <div className="neo-card backface-hidden rotate-y-180 absolute inset-0 flex flex-col justify-between rounded-[8px] p-4">
                <div className="min-h-0 overflow-y-auto pb-1 pr-1">
                  <div className="flex items-center justify-between border-b border-dashed border-[#1A1A1A] pb-2.5">
                    <span className="neo-tag-lime rounded-full border border-[#1A1A1A] px-2 py-0.5 font-mono text-[9px] font-black tracking-wider">
                      PINCUT PAPER · BACKSIDE
                    </span>
                    <Film className="h-4 w-4" />
                  </div>

                  <div className="mt-3 grid grid-cols-2 gap-2 rounded-lg border border-[#1A1A1A] bg-white p-2.5 font-mono text-[10px]">
                    <div>
                      <span className="block text-[9px] text-zinc-600">LAYOUT</span>
                      {layout.label}
                    </div>
                    <div>
                      <span className="block text-[9px] text-zinc-600">KHUNG</span>
                      {frame.label}
                    </div>
                    <div>
                      <span className="block text-[9px] text-zinc-600">MÀU FILM</span>
                      {filter.label}
                    </div>
                    <div>
                      <span className="block text-[9px] text-zinc-600">NGÀY CHỤP</span>
                      {strip.dateStamp}
                    </div>
                  </div>

                  <p className="mt-4 text-[11px] font-bold uppercase tracking-wider">
                    Lời nhắn viết tay từ bạn bè ({strip.notes.length})
                  </p>

                  <div className="mt-2 space-y-2">
                    {strip.notes.length === 0 ? (
                      <p className="rounded-lg border border-dashed border-[#1A1A1A] p-3 text-center font-hand text-base text-zinc-600">
                        Chưa có lời nhắn nào. Viết vài dòng lên mặt sau tấm ảnh nhé!
                      </p>
                    ) : (
                      strip.notes.map((note) => (
                        <div
                          key={note.id}
                          className="neo-card-sm rounded-lg bg-[#FFF8D6] px-3 py-2"
                        >
                          <p className="font-hand text-[16px] leading-snug text-zinc-800">
                            “{note.text}”
                          </p>
                          <p className="mt-1 text-[10px] font-semibold text-amber-800/70">
                            — {note.authorName} · {note.createdAt}
                          </p>
                        </div>
                      ))
                    )}
                  </div>
                </div>

                <p className="pt-2 text-center font-mono text-[9px] tracking-[0.22em] text-zinc-600">
                  PRINTED ON PINCUT ARCHIVE
                </p>
              </div>
            </div>
          </div>

          {/* Visibility & Tagged Friends Row */}
          <div className="mt-3 flex flex-wrap items-center justify-center gap-1.5">
            <span className={`neo-card-sm inline-flex items-center gap-1 rounded-full px-2.5 py-1 text-[10px] font-bold ${
              strip.visibility === 'selected' ? 'neo-bg-accent-2' : 'bg-white'
            }`}>
              {strip.visibility === 'selected' ? (
                <>
                  <Lock className="h-3 w-3" />
                  Gửi riêng ({strip.recipientIds?.length ?? 1} bạn)
                </>
              ) : (
                <>
                  <Globe className="h-3 w-3" />
                  Tất cả bạn bè
                </>
              )}
            </span>
            {taggedFriends.map((tag) => (
              <button
                key={tag.userId}
                type="button"
                onClick={() => {
                  if (onVisitWall) {
                    onVisitWall(tag.userId);
                    onClose();
                  }
                }}
                className="neo-btn-sm neo-tag-lime inline-flex items-center gap-1 rounded-full py-0.5 pl-0.5 pr-2 text-[10px] font-bold"
              >
                <img
                  src={tag.avatar}
                  alt={tag.name}
                  className="h-4 w-4 rounded-full border border-[#1A1A1A] object-cover"
                />
                <Tag className="h-2.5 w-2.5" />
                {tag.name}
              </button>
            ))}
          </div>
        </div>
      </div>

      {/* Export Toast */}
      {exportStatus && (
        <div className="neo-card-sm neo-tag-lime mx-4 my-2 rounded-xl px-3 py-2 text-center text-xs font-bold" role="status">
          {exportStatus}
        </div>
      )}

      {/* Bottom Interaction Bar: Reactions + Write Note + Save PNG / Video */}
      <div className="shrink-0 space-y-2.5 border-t-2 border-[#1A1A1A] bg-[#FCF6EE] px-4 pb-5 pt-3">
        {/* Reactions Row */}
        <div className="flex items-center justify-between gap-1.5">
          {REACTION_META.map(({ type, icon: Icon }) => {
            const existing = strip.reactions.find((r) => r.type === type);
            const active = existing?.reactedByMe;
            return (
              <button
                key={type}
                type="button"
                onClick={() => onToggleReaction(strip.id, type)}
                aria-pressed={Boolean(active)}
                className={`neo-btn-sm flex flex-1 items-center justify-center gap-1 rounded-full py-1.5 text-xs font-extrabold ${
                  active ? 'bg-[#FF6B5B]' : 'bg-white'
                }`}
              >
                <Icon className={`h-3.5 w-3.5 ${active ? 'fill-current' : ''}`} />
                <span>{existing?.count ?? 0}</span>
              </button>
            );
          })}
        </div>

        {/* Note Textfield */}
        <form onSubmit={handleNoteSubmit} className="flex items-center gap-2">
          <input
            type="text"
            value={noteInput}
            onChange={(e) => setNoteInput(e.target.value)}
            placeholder="Viết lời nhắn lên mặt sau tấm ảnh..."
            className="neo-card-sm min-w-0 flex-1 rounded-full bg-white px-3.5 py-2 text-xs placeholder-zinc-500 focus:outline-2 focus:-outline-offset-4"
          />
          <button
            type="submit"
            className="neo-btn-sm neo-bg-accent flex h-8.5 w-8.5 shrink-0 items-center justify-center rounded-full disabled:opacity-40"
            disabled={!noteInput.trim()}
            aria-label="Gửi lời nhắn"
          >
            <Send className="h-3.5 w-3.5" />
          </button>
        </form>

        {/* Download Actions */}
        <div className="grid grid-cols-2 gap-2">
          <button
            type="button"
            onClick={handleDownloadPng}
            className="neo-btn neo-bg-accent-2 flex items-center justify-center gap-1.5 rounded-xl px-3 py-2.5 text-xs font-extrabold"
          >
            <Download className="h-3.5 w-3.5" />
            Lưu ảnh {isVipUser ? '4K' : 'HD'}
          </button>
          <button
            type="button"
            onClick={handleDownloadVideo}
            className="neo-btn flex items-center justify-center gap-1.5 rounded-xl bg-white px-3 py-2.5 text-xs font-extrabold"
          >
            <Video className="h-3.5 w-3.5" />
            Lưu Video BTS
          </button>
        </div>
      </div>
    </div>
  );
};
