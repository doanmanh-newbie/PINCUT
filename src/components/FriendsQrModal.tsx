import React, { useMemo, useState } from 'react';
import {
  Check,
  Copy,
  Crown,
  ExternalLink,
  QrCode,
  ScanLine,
  Search,
  UserPlus,
  X,
} from 'lucide-react';
import { QrCodeSvg } from '@/components/QrCodeSvg';
import { UserProfile } from '@/types/booth';

interface FriendsQrModalProps {
  currentUser: UserProfile;
  friends: UserProfile[];
  suggestions: UserProfile[];
  onClose: () => void;
  onAddFriend: (user: UserProfile) => void;
  onAddByUsername: (username: string) => void;
  onVisitWall: (userId: string) => void;
}

type ModalTab = 'friends' | 'search' | 'qr';

export const FriendsQrModal: React.FC<FriendsQrModalProps> = ({
  currentUser,
  friends,
  suggestions,
  onClose,
  onAddFriend,
  onAddByUsername,
  onVisitWall,
}) => {
  const [tab, setTab] = useState<ModalTab>('friends');
  const [query, setQuery] = useState('');
  const [copiedLink, setCopiedLink] = useState(false);
  const [scanSuccess, setScanSuccess] = useState<string | null>(null);

  const profileLink = `https://pincut.app/u/${currentUser.username}`;

  const filteredSuggestions = useMemo(() => {
    const q = query.trim().toLowerCase();
    if (!q) return suggestions;
    return suggestions.filter(
      (u) => u.name.toLowerCase().includes(q) || u.username.toLowerCase().includes(q)
    );
  }, [query, suggestions]);

  const handleCopyLink = () => {
    navigator.clipboard?.writeText(profileLink).catch(() => {});
    setCopiedLink(true);
    setTimeout(() => setCopiedLink(false), 2000);
  };

  const handleSimulateQrScan = () => {
    const nextCandidate = suggestions[0];
    if (nextCandidate) {
      onAddFriend(nextCandidate);
      setScanSuccess(`Đã quét QR & kết bạn với ${nextCandidate.name} (@${nextCandidate.username})!`);
    } else {
      const handle = `banthan.${Math.floor(10 + Math.random() * 89)}`;
      onAddByUsername(handle);
      setScanSuccess(`Đã quét QR & kết nối với @${handle}!`);
    }
    setTimeout(() => setScanSuccess(null), 3000);
  };

  const handleCustomUsernameSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    const clean = query.trim().replace(/^@/, '');
    if (!clean) return;
    const matched = suggestions.find((u) => u.username.toLowerCase() === clean.toLowerCase());
    if (matched) {
      onAddFriend(matched);
    } else {
      onAddByUsername(clean);
    }
    setQuery('');
    setTab('friends');
  };

  return (
    <div className="absolute inset-0 z-50 flex flex-col justify-end bg-[#1A1A1A]/50 p-2">
      <div className="neo-card flex max-h-[94%] flex-col overflow-hidden rounded-[22px] text-[#1A1A1A]">
        {/* Drag Handle + Header */}
        <div className="neo-bg-accent-2 flex flex-col items-center border-b-2 border-[#1A1A1A] px-4 pb-3 pt-2.5">
          <div className="mb-2.5 h-1 w-10 rounded-full bg-[#1A1A1A]/40" />
          <div className="flex w-full items-center justify-between">
            <h2 className="text-base font-extrabold">Bạn bè & Kết bạn QR</h2>
            <button
              type="button"
              onClick={onClose}
              className="neo-btn-sm flex h-8 w-8 items-center justify-center rounded-full bg-white"
              aria-label="Đóng"
            >
              <X className="h-4 w-4" />
            </button>
          </div>

          {/* 3 Segments */}
          <div className="neo-card-sm mt-3 grid w-full grid-cols-3 gap-1 rounded-xl bg-[#FCF6EE] p-1">
            {[
              { id: 'friends' as ModalTab, label: `Bạn bè (${friends.length})` },
              { id: 'search' as ModalTab, label: 'Tìm theo tên' },
              { id: 'qr' as ModalTab, label: 'QR & Link' },
            ].map((item) => (
              <button
                key={item.id}
                type="button"
                onClick={() => setTab(item.id)}
                aria-pressed={tab === item.id}
                className={`rounded-lg border px-1 py-1.5 text-xs font-extrabold transition ${
                  tab === item.id
                    ? 'neo-bg-accent border-[#1A1A1A]'
                    : 'border-transparent text-zinc-700 hover:bg-white'
                }`}
              >
                {item.label}
              </button>
            ))}
          </div>
        </div>

        {/* Content */}
        <div className="no-scrollbar flex-1 overflow-y-auto px-4 py-4">
          {tab === 'friends' && (
            <div className="space-y-2.5">
              {friends.map((friend) => (
                <div
                  key={friend.id}
                  className="neo-card-white flex items-center justify-between gap-2 rounded-2xl p-3"
                >
                  <div className="flex min-w-0 items-center gap-3">
                    <div className="relative shrink-0">
                      <img
                        src={friend.avatar}
                        alt={friend.name}
                        className="h-10 w-10 rounded-full border-[1.5px] border-[#1A1A1A] object-cover"
                      />
                      {friend.isVip && (
                        <span className="neo-tag-lime absolute -bottom-0.5 -right-0.5 flex h-4 w-4 items-center justify-center rounded-full border border-[#1A1A1A]">
                          <Crown className="h-2.5 w-2.5" />
                        </span>
                      )}
                    </div>
                    <div className="min-w-0">
                      <p className="truncate text-sm font-bold text-zinc-900">{friend.name}</p>
                      <p className="truncate text-xs text-zinc-500">@{friend.username}</p>
                    </div>
                  </div>

                  <button
                    type="button"
                    onClick={() => {
                      onVisitWall(friend.id);
                      onClose();
                    }}
                    className="neo-btn-sm neo-bg-accent-2 flex shrink-0 items-center gap-1 rounded-full px-3 py-1.5 text-[11px] font-extrabold"
                  >
                    Xem tường
                    <ExternalLink className="h-3 w-3" />
                  </button>
                </div>
              ))}
            </div>
          )}

          {tab === 'search' && (
            <div className="space-y-3">
              <form onSubmit={handleCustomUsernameSubmit} className="flex items-center gap-2">
                <div className="neo-card-sm flex min-w-0 flex-1 items-center gap-2 rounded-2xl bg-white px-3 py-2.5 focus-within:outline-2 focus-within:-outline-offset-4">
                  <Search className="h-4 w-4 shrink-0" />
                  <input
                    type="text"
                    value={query}
                    onChange={(e) => setQuery(e.target.value)}
                    placeholder="Nhập tên hoặc @username..."
                    className="min-w-0 flex-1 bg-transparent text-xs font-medium placeholder-zinc-500 outline-none"
                  />
                </div>
                <button
                  type="submit"
                  disabled={!query.trim()}
                  className="neo-btn neo-bg-accent shrink-0 rounded-2xl px-3.5 py-2.5 text-xs font-extrabold disabled:opacity-40"
                >
                  Kết bạn
                </button>
              </form>

              <p className="font-mono text-[10px] font-black uppercase tracking-wider text-zinc-700">
                Gợi ý quanh bạn
              </p>

              {filteredSuggestions.length === 0 ? (
                <div className="rounded-2xl border border-dashed border-[#1A1A1A] bg-white p-5 text-center">
                  <p className="text-xs font-semibold text-zinc-600">
                    Bấm nút “Kết bạn” để thêm nhanh @{query.trim().replace(/^@/, '')}
                  </p>
                </div>
              ) : (
                <div className="space-y-2.5">
                  {filteredSuggestions.map((person) => (
                    <div
                      key={person.id}
                      className="neo-card-white flex items-center justify-between gap-2 rounded-2xl p-3"
                    >
                      <div className="flex min-w-0 items-center gap-3">
                        <img
                          src={person.avatar}
                          alt={person.name}
                          className="h-10 w-10 shrink-0 rounded-full border-[1.5px] border-[#1A1A1A] object-cover"
                        />
                        <div className="min-w-0">
                          <p className="truncate text-sm font-bold text-zinc-900">{person.name}</p>
                          <p className="truncate text-xs text-zinc-500">@{person.username}</p>
                        </div>
                      </div>
                      <button
                        type="button"
                        onClick={() => onAddFriend(person)}
                        className="neo-btn-sm neo-tag-lime flex shrink-0 items-center gap-1 rounded-full px-3 py-1.5 text-xs font-extrabold"
                      >
                        <UserPlus className="h-3.5 w-3.5" />
                        Thêm
                      </button>
                    </div>
                  ))}
                </div>
              )}
            </div>
          )}

          {tab === 'qr' && (
            <div className="flex flex-col items-center">
              {/* Collectible Photobooth Ticket QR Card */}
              <div className="neo-card-white w-full max-w-[300px] rounded-[22px] p-5 text-center">
                <div className="flex items-center justify-between border-b border-dashed border-[#1A1A1A] pb-3">
                  <span className="neo-tag-lime rounded-full border border-[#1A1A1A] px-2 py-0.5 font-mono text-[10px] font-black tracking-[0.16em]">
                    PINCUT TICKET
                  </span>
                  <QrCode className="h-4 w-4" />
                </div>

                <div className="mt-3 flex flex-col items-center">
                  <img
                    src={currentUser.avatar}
                    alt={currentUser.name}
                    className="neo-card-sm h-12 w-12 rounded-full object-cover"
                  />
                  <h3 className="mt-1.5 text-base font-extrabold text-zinc-900">
                    {currentUser.name}
                  </h3>
                  <p className="font-mono text-xs font-semibold text-zinc-500">
                    @{currentUser.username}
                  </p>
                </div>

                <div className="neo-card-sm my-4 inline-flex rounded-2xl bg-white p-3">
                  <QrCodeSvg seed={currentUser.qrCodeSeed} size={156} />
                </div>

                <p className="font-mono text-[10px] text-zinc-600">
                  QUÉT MÃ ĐỂ XEM TƯỜNG ẢNH & KẾT BẠN
                </p>
              </div>

              {scanSuccess && (
                <div className="neo-card-sm neo-tag-lime mt-3 w-full max-w-[300px] rounded-xl px-3 py-2 text-center text-xs font-bold" role="status">
                  {scanSuccess}
                </div>
              )}

              {/* Copy Link + Simulate Scan QR */}
              <div className="mt-4 grid w-full max-w-[300px] grid-cols-2 gap-2">
                <button
                  type="button"
                  onClick={handleCopyLink}
                  className={`neo-btn flex items-center justify-center gap-1.5 rounded-xl py-2.5 text-xs font-extrabold ${
                    copiedLink ? 'neo-tag-lime' : 'neo-bg-accent-2'
                  }`}
                >
                  {copiedLink ? (
                    <Check className="h-4 w-4" />
                  ) : (
                    <Copy className="h-4 w-4" />
                  )}
                  {copiedLink ? 'Đã chép link' : 'Chép QR Link'}
                </button>
                <button
                  type="button"
                  onClick={handleSimulateQrScan}
                  className="neo-btn neo-bg-accent flex items-center justify-center gap-1.5 rounded-xl py-2.5 text-xs font-extrabold"
                >
                  <ScanLine className="h-4 w-4" />
                  Quét QR bạn
                </button>
              </div>
            </div>
          )}
        </div>
      </div>
    </div>
  );
};
