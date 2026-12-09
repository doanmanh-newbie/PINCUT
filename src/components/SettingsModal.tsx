import React from 'react';
import { Check, Crown, Palette, Settings, Sparkles, X } from 'lucide-react';
import { APP_RETRO_THEMES, WALL_THEMES } from '@/data/boothPresets';
import { AppRetroThemeId, UserProfile, WallThemeId } from '@/types/booth';

interface SettingsModalProps {
  currentUser: UserProfile;
  retroTheme: AppRetroThemeId;
  onSelectRetroTheme: (theme: AppRetroThemeId) => void;
  onChangeWallTheme: (theme: WallThemeId) => void;
  onOpenVip: () => void;
  onClose: () => void;
}

export const SettingsModal: React.FC<SettingsModalProps> = ({
  currentUser,
  retroTheme,
  onSelectRetroTheme,
  onChangeWallTheme,
  onOpenVip,
  onClose,
}) => {
  return (
    <div className="absolute inset-0 z-50 flex flex-col justify-end bg-[#1A1A1A]/50 p-2">
      <div className="neo-card flex max-h-[92%] flex-col overflow-hidden rounded-[22px] text-[#1A1A1A]">
        {/* Retro Header */}
        <div className="neo-bg-accent flex shrink-0 items-center justify-between border-b-2 border-[#1A1A1A] px-4 py-3">
          <div className="flex items-center gap-2">
            <span className="neo-card-sm flex h-8 w-8 items-center justify-center rounded-xl bg-white">
              <Settings className="h-4 w-4" />
            </span>
            <div>
              <h2 className="font-display text-base font-extrabold leading-tight">
                Cài đặt & Màu Retro
              </h2>
              <p className="font-mono text-[9.5px] font-bold uppercase tracking-wider opacity-80">
                PINCUT SOFT NEO-BRUTALISM
              </p>
            </div>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="neo-btn-sm flex h-8 w-8 items-center justify-center rounded-full bg-white"
            aria-label="Đóng cài đặt"
          >
            <X className="h-4 w-4" />
          </button>
        </div>

        <div className="no-scrollbar flex-1 space-y-4 overflow-y-auto bg-[#FAF3EB] p-4">
          {/* Section 1: Prominent Retro App Color Themes */}
          <section>
            <div className="mb-2 flex items-center justify-between">
              <span className="flex items-center gap-1.5 font-mono text-[10px] font-bold uppercase tracking-wider">
                <Palette className="h-3.5 w-3.5" />
                Khung màu ứng dụng Retro
              </span>
              <span className="neo-tag-lime rounded-full border-[1.4px] border-[#1A1A1A] px-2 py-0.5 font-mono text-[9px] font-bold">
                4 BẢNG MÀU
              </span>
            </div>

            <div className="grid grid-cols-2 gap-2.5">
              {APP_RETRO_THEMES.map((item) => {
                const active = retroTheme === item.id;
                return (
                  <button
                    key={item.id}
                    type="button"
                    aria-pressed={active}
                    onClick={() => onSelectRetroTheme(item.id)}
                    className={`neo-btn flex flex-col overflow-hidden rounded-[14px] text-left ${
                      active ? 'bg-white ring-2 ring-[#1A1A1A] ring-offset-1' : 'bg-[#FCF6EE]'
                    }`}
                  >
                    {/* Dotted Retro Frame Preview Banner */}
                    <div
                      className="relative flex h-14 w-full items-center justify-center border-b-[1.8px] border-[#1A1A1A] p-2"
                      style={{
                        backgroundColor: item.backdrop,
                        backgroundImage: 'radial-gradient(#1A1A1A 1.1px, transparent 1.1px)',
                        backgroundSize: '12px 12px',
                      }}
                    >
                      {/* Mini App Card Preview inside the Retro Frame */}
                      <div className="flex w-[84%] items-center justify-between rounded-[8px] border-[1.5px] border-[#1A1A1A] bg-[#FCF6EE] px-2 py-1 shadow-[2px_2px_0px_#1A1A1A]">
                        <div className="flex items-center gap-1">
                          <span
                            className="h-3.5 w-3.5 rounded-[4px] border border-[#1A1A1A]"
                            style={{ backgroundColor: item.accent }}
                          />
                          <span
                            className="h-3.5 w-3.5 rounded-full border border-[#1A1A1A]"
                            style={{ backgroundColor: item.accent2 }}
                          />
                          <span
                            className="h-3.5 w-3.5 rounded-full border border-[#1A1A1A]"
                            style={{ backgroundColor: item.tag }}
                          />
                        </div>
                        {active && (
                          <span className="flex h-4.5 w-4.5 items-center justify-center rounded-full border-[1.4px] border-[#1A1A1A] bg-[#1A1A1A] text-white">
                            <Check className="h-2.5 w-2.5 stroke-[3]" />
                          </span>
                        )}
                      </div>
                    </div>

                    <div className="px-2.5 py-2">
                      <p className="font-display text-xs font-extrabold leading-tight">
                        {item.label}
                      </p>
                      <p className="mt-0.5 font-mono text-[9.5px] text-zinc-600">
                        {item.subtitle}
                      </p>
                    </div>
                  </button>
                );
              })}
            </div>
          </section>

          {/* Section 2: Quick Wall Surface Picker */}
          <section className="neo-card-white rounded-[16px] p-3">
            <p className="mb-2 font-mono text-[10px] font-bold uppercase tracking-wider text-zinc-700">
              Nền tường cá nhân
            </p>
            <div className="flex flex-wrap gap-1.5">
              {WALL_THEMES.map((wt) => {
                const locked = wt.isVip && !currentUser.isVip;
                const active = currentUser.wallTheme === wt.id;
                return (
                  <button
                    key={wt.id}
                    type="button"
                    aria-pressed={active}
                    onClick={() => {
                      if (locked) {
                        onOpenVip();
                        return;
                      }
                      onChangeWallTheme(wt.id);
                    }}
                    className={`neo-btn-sm flex items-center gap-1.5 rounded-lg px-2.5 py-1 text-[10.5px] font-extrabold ${
                      active ? 'neo-bg-accent' : 'bg-[#FCF6EE]'
                    }`}
                  >
                    <span
                      className="h-2.5 w-2.5 rounded-full border border-[#1A1A1A]"
                      style={{ backgroundColor: wt.swatch }}
                    />
                    {wt.label}
                    {wt.isVip && <Crown className="h-2.5 w-2.5" />}
                  </button>
                );
              })}
            </div>
          </section>

          {/* Section 3: Profile & PINCUT+ Card */}
          <section className="neo-card-white flex items-center justify-between gap-3 rounded-[16px] p-3">
            <div className="flex min-w-0 items-center gap-2.5">
              <img
                src={currentUser.avatar}
                alt={currentUser.name}
                className="neo-card-sm h-10 w-10 shrink-0 rounded-full object-cover"
              />
              <div className="min-w-0">
                <div className="flex items-center gap-1.5">
                  <p className="truncate font-display text-sm font-extrabold">
                    {currentUser.name}
                  </p>
                  <span className="neo-tag-lime rounded-full border border-[#1A1A1A] px-1.5 py-[0.5px] font-mono text-[8.5px] font-bold">
                    @{currentUser.username}
                  </span>
                </div>
                <p className="mt-0.5 text-[11px] font-semibold text-zinc-600">
                  {currentUser.isVip ? 'Đang bật PINCUT+ VIP' : 'Gói Miễn Phí'}
                </p>
              </div>
            </div>
            <button
              type="button"
              onClick={() => {
                onClose();
                onOpenVip();
              }}
              className="neo-btn-sm neo-bg-accent-2 flex shrink-0 items-center gap-1 rounded-[10px] px-2.5 py-1.5 text-[11px] font-extrabold"
            >
              <Sparkles className="h-3 w-3" />
              {currentUser.isVip ? 'VIP' : 'Nâng cấp'}
            </button>
          </section>
        </div>
      </div>
    </div>
  );
};
