import React, { useCallback, useEffect, useRef, useState } from 'react';
import {
  Camera,
  Crown,
  ImagePlus,
  MessageSquareText,
  RectangleHorizontal,
  RectangleVertical,
  RefreshCw,
  Sparkles,
  Timer,
  Users,
  Video,
  X,
  Zap,
  ZapOff,
} from 'lucide-react';
import {
  DAILY_PROMPTS,
  FILTER_PRESETS,
  getEffectiveLayout,
  getFilterPreset,
  LAYOUT_PRESETS,
  VIRTUAL_STUDIO_BACKDROPS,
} from '@/data/boothPresets';
import {
  CaptureMode,
  CollabDraft,
  FilterPresetId,
  FlashMode,
  PhotoStrip,
  StripLayoutId,
  StripOrientation,
  TimerSeconds,
  UserProfile,
} from '@/types/booth';

interface BoothCameraViewProps {
  currentUser: UserProfile;
  activeCollab: CollabDraft | null;
  targetFriendName?: string;
  onClearTargetFriend: () => void;
  onClearCollab: () => void;
  onOpenVip: () => void;
  onStripCaptured: (draft: PhotoStrip) => void;
}

const TIMER_OPTIONS: TimerSeconds[] = [3, 5, 7, 0];

export const BoothCameraView: React.FC<BoothCameraViewProps> = ({
  currentUser,
  activeCollab,
  targetFriendName,
  onClearTargetFriend,
  onClearCollab,
  onOpenVip,
  onStripCaptured,
}) => {
  const [captureMode, setCaptureMode] = useState<CaptureMode>('strip');
  const [layoutId, setLayoutId] = useState<StripLayoutId>('1x4');
  const [orientation, setOrientation] = useState<StripOrientation>('portrait');
  const [isDeviceLandscape, setIsDeviceLandscape] = useState<boolean>(() =>
    typeof window !== 'undefined'
      ? window.matchMedia('(orientation: landscape) and (max-height: 560px)').matches
      : false
  );
  const [filterId, setFilterId] = useState<FilterPresetId>('studio');
  const [timerSec, setTimerSec] = useState<TimerSeconds>(3);
  const [flashMode, setFlashMode] = useState<FlashMode>('ring');
  const [recordBts, setRecordBts] = useState<boolean>(true);
  const [quickCaption, setQuickCaption] = useState<string>('');
  const [showCaptionInput, setShowCaptionInput] = useState<boolean>(false);

  // Prompt & virtual studio preview fallback
  const [promptIdx, setPromptIdx] = useState<number>(0);
  const [backdropIdx, setBackdropIdx] = useState<number>(0);
  const [useLiveCamera, setUseLiveCamera] = useState<boolean>(false);
  const [cameraError, setCameraError] = useState<string | null>(null);
  const [isMirrored, setIsMirrored] = useState<boolean>(true);

  // Shooting session state
  const [isShooting, setIsShooting] = useState<boolean>(false);
  const [countdown, setCountdown] = useState<number | null>(null);
  const [flashActive, setFlashActive] = useState<boolean>(false);
  const [capturedPhotos, setCapturedPhotos] = useState<string[]>([]);
  const [btsFrames, setBtsFrames] = useState<string[]>([]);
  const [isRecordingVideo, setIsRecordingVideo] = useState<boolean>(false);
  const [videoSeconds, setVideoSeconds] = useState<number>(0);

  const videoRef = useRef<HTMLVideoElement | null>(null);
  const streamRef = useRef<MediaStream | null>(null);
  const mediaRecorderRef = useRef<MediaRecorder | null>(null);
  const recordedChunksRef = useRef<BlobPart[]>([]);
  const fileInputRef = useRef<HTMLInputElement | null>(null);
  const shootingAbortRef = useRef<boolean>(false);

  const activeLayout = getEffectiveLayout(activeCollab ? '1x4' : layoutId, orientation);
  const activeFilter = getFilterPreset(filterId);
  const totalNeededShots = activeCollab ? 2 : activeLayout.shotCount;
  const currentBackdrop = VIRTUAL_STUDIO_BACKDROPS[backdropIdx % VIRTUAL_STUDIO_BACKDROPS.length];
  const isLandscape = orientation === 'landscape';

  // Auto-adapt when the user rotates their mobile device horizontally
  useEffect(() => {
    if (typeof window === 'undefined' || !window.matchMedia) return;
    const mq = window.matchMedia('(orientation: landscape) and (max-height: 560px)');
    const handleChange = (e: MediaQueryListEvent | MediaQueryList) => {
      setIsDeviceLandscape(e.matches);
      if (e.matches) {
        setOrientation('landscape');
      }
    };
    handleChange(mq);
    mq.addEventListener('change', handleChange);
    return () => mq.removeEventListener('change', handleChange);
  }, []);

  const stopLiveStream = useCallback(() => {
    if (streamRef.current) {
      streamRef.current.getTracks().forEach((t) => t.stop());
      streamRef.current = null;
    }
    setUseLiveCamera(false);
  }, []);

  useEffect(() => {
    return () => {
      shootingAbortRef.current = true;
      stopLiveStream();
    };
  }, [stopLiveStream]);

  const toggleLiveCamera = async () => {
    if (useLiveCamera) {
      stopLiveStream();
      return;
    }
    setCameraError(null);
    try {
      if (!navigator.mediaDevices?.getUserMedia) {
        throw new Error('Trình duyệt không hỗ trợ webcam.');
      }
      const stream = await navigator.mediaDevices.getUserMedia({
        video: {
          facingMode: 'user',
          width: { ideal: isLandscape ? 1280 : 960 },
          height: { ideal: isLandscape ? 960 : 1280 },
        },
        audio: false,
      });
      streamRef.current = stream;
      setUseLiveCamera(true);
      requestAnimationFrame(() => {
        if (videoRef.current) {
          videoRef.current.srcObject = stream;
          videoRef.current.play().catch(() => {});
        }
      });
    } catch {
      setCameraError('Không truy cập được camera — đang dùng chế độ Studio Ảo để bạn trải nghiệm.');
      setTimeout(() => setCameraError(null), 3500);
    }
  };

  const captureSingleFrame = useCallback(
    (shotIndex: number): string => {
      if (useLiveCamera && videoRef.current && videoRef.current.videoWidth > 0) {
        const video = videoRef.current;
        const vw = video.videoWidth;
        const vh = video.videoHeight;
        const targetRatio = isLandscape ? 4 / 3 : 3 / 4;
        const srcRatio = vw / vh;
        let sx = 0;
        let sy = 0;
        let sw = vw;
        let sh = vh;
        if (srcRatio > targetRatio) {
          sw = vh * targetRatio;
          sx = (vw - sw) / 2;
        } else {
          sh = vw / targetRatio;
          sy = (vh - sh) / 2;
        }

        const canvas = document.createElement('canvas');
        canvas.width = isLandscape ? 1200 : 900;
        canvas.height = isLandscape ? 900 : 1200;
        const ctx = canvas.getContext('2d');
        if (ctx) {
          if (isMirrored) {
            ctx.translate(canvas.width, 0);
            ctx.scale(-1, 1);
          }
          ctx.drawImage(video, sx, sy, sw, sh, 0, 0, canvas.width, canvas.height);
          return canvas.toDataURL('image/jpeg', 0.9);
        }
      }
      // Virtual Studio mode cycles poses naturally across each cut
      const sample = VIRTUAL_STUDIO_BACKDROPS[(backdropIdx + shotIndex) % VIRTUAL_STUDIO_BACKDROPS.length];
      return sample.photo;
    },
    [backdropIdx, isLandscape, isMirrored, useLiveCamera]
  );

  const finishSession = useCallback(
    (shots: string[], bts: string[], recordedVideoUrl?: string, isVideoClip = false) => {
      const now = new Date();
      const dateStamp = `${now.getFullYear()}.${String(now.getMonth() + 1).padStart(2, '0')}.${String(now.getDate()).padStart(2, '0')}`;

      const finalPhotos = activeCollab
        ? [...activeCollab.firstHalfPhotos, ...shots.slice(0, 2)]
        : shots;

      const draft: PhotoStrip = {
        id: `strip-${Date.now()}`,
        ownerId: currentUser.id,
        ownerName: currentUser.name,
        ownerUsername: currentUser.username,
        ownerAvatar: currentUser.avatar,
        layout: activeCollab ? '1x4' : isVideoClip ? '1x2' : layoutId,
        orientation,
        frame: activeCollab ? activeCollab.frame : 'matte-white',
        filter: filterId,
        pin: 'washi-coral',
        photos: finalPhotos,
        btsFrames: bts.length > 0 ? bts : finalPhotos,
        recordedVideoUrl,
        isVideoClip,
        caption:
          quickCaption.trim() ||
          (activeCollab
            ? `Chụp ghép 2+2 cùng ${activeCollab.starterName}`
            : isVideoClip
              ? 'Khoảnh khắc Video Booth hôm nay'
              : ''),
        captionFont: 'hand',
        dateStamp,
        locationStamp: 'SAIGON',
        showDateStamp: true,
        createdAtLabel: 'Vừa xong',
        tiltDeg: Number(((Math.random() - 0.5) * 4).toFixed(1)),
        reactions: [],
        notes: [],
        isCollab: Boolean(activeCollab),
        collabPartnerName: activeCollab?.starterName,
        isVipExport: currentUser.isVip,
      };

      setCapturedPhotos([]);
      setBtsFrames([]);
      setIsShooting(false);
      setCountdown(null);
      onStripCaptured(draft);
    },
    [activeCollab, currentUser, filterId, layoutId, onStripCaptured, orientation, quickCaption]
  );

  const triggerShutterFlash = () => {
    if (flashMode !== 'off') {
      setFlashActive(true);
      setTimeout(() => setFlashActive(false), 320);
    }
  };

  const runAutoStripSession = async () => {
    if (isShooting) return;
    shootingAbortRef.current = false;
    setIsShooting(true);
    setCapturedPhotos([]);
    setBtsFrames([]);

    // Start live BTS MediaRecorder if live camera is active & BTS enabled
    let activeRecorder: MediaRecorder | null = null;
    recordedChunksRef.current = [];
    if (useLiveCamera && streamRef.current && recordBts && typeof MediaRecorder !== 'undefined') {
      try {
        activeRecorder = new MediaRecorder(streamRef.current);
        activeRecorder.ondataavailable = (e) => {
          if (e.data.size > 0) recordedChunksRef.current.push(e.data);
        };
        activeRecorder.start();
        mediaRecorderRef.current = activeRecorder;
      } catch {
        activeRecorder = null;
      }
    }

    const collectedShots: string[] = [];
    const collectedBts: string[] = [];

    for (let i = 0; i < totalNeededShots; i += 1) {
      if (shootingAbortRef.current) return;

      // Countdown before each shot (shorter pause when manual/0s -> fast 1s snap)
      const waitSecs = timerSec === 0 ? 1 : timerSec;
      for (let s = waitSecs; s >= 1; s -= 1) {
        if (shootingAbortRef.current) return;
        setCountdown(s);
        if (recordBts) {
          collectedBts.push(captureSingleFrame(i + s));
        }
        await new Promise((r) => setTimeout(r, timerSec === 0 ? 380 : 820));
      }

      if (shootingAbortRef.current) return;
      setCountdown(null);
      triggerShutterFlash();

      const photo = captureSingleFrame(i);
      collectedShots.push(photo);
      collectedBts.push(photo);
      setCapturedPhotos([...collectedShots]);
      setBtsFrames([...collectedBts]);

      // Advance virtual backdrop pose subtly for realistic next cut
      if (!useLiveCamera) {
        setBackdropIdx((prev) => (prev + 1) % VIRTUAL_STUDIO_BACKDROPS.length);
      }

      if (i < totalNeededShots - 1) {
        await new Promise((r) => setTimeout(r, 420));
      }
    }

    if (activeRecorder && activeRecorder.state !== 'inactive') {
      const blobUrl = await new Promise<string | undefined>((resolve) => {
        activeRecorder!.onstop = () => {
          const blob = new Blob(recordedChunksRef.current, { type: 'video/webm' });
          resolve(URL.createObjectURL(blob));
        };
        activeRecorder!.stop();
      });
      finishSession(collectedShots, collectedBts, blobUrl, false);
    } else {
      finishSession(collectedShots, collectedBts, undefined, false);
    }
  };

  // Direct Video Booth recording mode
  const toggleVideoRecording = () => {
    if (isRecordingVideo) {
      setIsRecordingVideo(false);
      const captured = [captureSingleFrame(0), captureSingleFrame(1)];
      if (mediaRecorderRef.current && mediaRecorderRef.current.state !== 'inactive') {
        const rec = mediaRecorderRef.current;
        rec.onstop = () => {
          const blob = new Blob(recordedChunksRef.current, { type: 'video/webm' });
          const url = URL.createObjectURL(blob);
          finishSession(captured, [...btsFrames, ...captured], url, true);
        };
        rec.stop();
      } else {
        const bts =
          btsFrames.length >= 2
            ? btsFrames
            : VIRTUAL_STUDIO_BACKDROPS.slice(0, 4).map((b) => b.photo);
        finishSession(captured, bts, undefined, true);
      }
      return;
    }

    setVideoSeconds(0);
    setBtsFrames([]);
    setIsRecordingVideo(true);
    recordedChunksRef.current = [];

    if (useLiveCamera && streamRef.current && typeof MediaRecorder !== 'undefined') {
      try {
        const rec = new MediaRecorder(streamRef.current);
        rec.ondataavailable = (e) => {
          if (e.data.size > 0) recordedChunksRef.current.push(e.data);
        };
        rec.start();
        mediaRecorderRef.current = rec;
      } catch {
        // Fallback to frame capture
      }
    }
  };

  useEffect(() => {
    if (!isRecordingVideo) return;
    const interval = window.setInterval(() => {
      setVideoSeconds((s) => {
        const next = s + 1;
        if (next >= 8) {
          // Auto-finish after 8s reel
          setIsRecordingVideo(false);
          const captured = [captureSingleFrame(0), captureSingleFrame(2)];
          if (mediaRecorderRef.current && mediaRecorderRef.current.state !== 'inactive') {
            const rec = mediaRecorderRef.current;
            rec.onstop = () => {
              const blob = new Blob(recordedChunksRef.current, { type: 'video/webm' });
              finishSession(captured, VIRTUAL_STUDIO_BACKDROPS.slice(0, 4).map((b) => b.photo), URL.createObjectURL(blob), true);
            };
            rec.stop();
          } else {
            finishSession(captured, VIRTUAL_STUDIO_BACKDROPS.slice(0, 5).map((b) => b.photo), undefined, true);
          }
          return 0;
        }
        return next;
      });
      setBtsFrames((prev) => [...prev, captureSingleFrame(prev.length)]);
      if (!useLiveCamera) {
        setBackdropIdx((b) => (b + 1) % VIRTUAL_STUDIO_BACKDROPS.length);
      }
    }, 950);
    return () => window.clearInterval(interval);
  }, [captureSingleFrame, finishSession, isRecordingVideo, useLiveCamera]);

  const handleUploadPhotos = (e: React.ChangeEvent<HTMLInputElement>) => {
    const files = Array.from(e.target.files ?? []);
    if (files.length === 0) return;
    const urls = files.map((f) => URL.createObjectURL(f));
    const padded: string[] = [];
    for (let i = 0; i < totalNeededShots; i += 1) {
      padded.push(urls[i % urls.length]);
    }
    finishSession(padded, padded, undefined, false);
    e.target.value = '';
  };

  const cycleTimer = () => {
    const idx = TIMER_OPTIONS.indexOf(timerSec);
    setTimerSec(TIMER_OPTIONS[(idx + 1) % TIMER_OPTIONS.length]);
  };

  const cycleFlash = () => {
    setFlashMode((prev) => (prev === 'off' ? 'ring' : prev === 'ring' ? 'burst' : 'off'));
  };

  const toggleOrientation = () => {
    if (isShooting || isRecordingVideo) return;
    const next: StripOrientation = orientation === 'portrait' ? 'landscape' : 'portrait';
    setOrientation(next);
    // Re-apply camera track dimensions cleanly if webcam is currently active
    const track = streamRef.current?.getVideoTracks?.()[0];
    if (track?.applyConstraints) {
      track
        .applyConstraints({
          width: { ideal: next === 'landscape' ? 1280 : 960 },
          height: { ideal: next === 'landscape' ? 960 : 1280 },
        })
        .catch(() => {});
    }
  };

  return (
    <div
      className={`relative flex h-full bg-[#FAF3EB] text-[#1A1A1A] ${
        isDeviceLandscape ? 'flex-row' : 'flex-col'
      }`}
    >
      {/* Context Banner: Target Friend or Active 2+2 Collab */}
      {!isDeviceLandscape && (activeCollab || targetFriendName) && (
        <div className="neo-card-sm neo-tag-lime mx-3 mt-2 flex items-center justify-between rounded-xl px-3 py-1.5 text-xs">
          <div className="flex items-center gap-2 overflow-hidden">
            <Users className="h-3.5 w-3.5 shrink-0" />
            <span className="truncate font-extrabold">
              {activeCollab
                ? `Chụp ghép 2+2 với ${activeCollab.starterName} (chụp 2 khung cuối)`
                : `Chụp nối vào dây ảnh của ${targetFriendName}`}
            </span>
          </div>
          <button
            type="button"
            onClick={activeCollab ? onClearCollab : onClearTargetFriend}
            className="ml-2 rounded-full border border-[#1A1A1A] bg-white p-0.5 text-[#1A1A1A]"
            aria-label="Bỏ người nhận"
          >
            <X className="h-3.5 w-3.5" />
          </button>
        </div>
      )}

      {/* Main Viewfinder Frame with Optional Ring-Flash Studio Softbox Border */}
      <div
        className={`relative flex min-h-0 min-w-0 flex-1 items-center justify-center overflow-hidden rounded-[22px] border-2 border-[#1A1A1A] bg-[#18181B] shadow-[4px_4px_0px_#1A1A1A] ${
          isDeviceLandscape ? 'my-2 ml-2' : 'mx-3 mt-2'
        }`}
      >
        {/* Centered Viewfinder Stage — automatically crops to true 4:3 horizontal frame in Landscape mode */}
        <div
          className={`relative overflow-hidden bg-zinc-900 transition-all duration-300 ${
            isLandscape && !isDeviceLandscape
              ? 'aspect-[4/3] w-full rounded-[20px] shadow-[0_0_0_1px_rgba(255,255,255,0.12)]'
              : 'h-full w-full'
          }`}
        >
        {/* Ring Flash Warm Softbox Glow */}
        {flashMode === 'ring' && (
          <div
            className={`pointer-events-none absolute inset-0 z-20 border-[6px] border-[#FFF5DF]/85 shadow-[inset_0_0_28px_rgba(255,245,223,0.55)] ${
              isLandscape && !isDeviceLandscape ? 'rounded-[20px]' : 'rounded-[24px]'
            }`}
          />
        )}

        {/* Live Video or Virtual Studio Preview */}
        {useLiveCamera ? (
          <video
            ref={videoRef}
            autoPlay
            playsInline
            muted
            className={`h-full w-full object-cover ${isMirrored ? '-scale-x-100' : ''}`}
            style={{ filter: activeFilter.cssFilter }}
          />
        ) : (
          <div className="relative h-full w-full overflow-hidden">
            <img
              src={currentBackdrop.photo}
              alt={currentBackdrop.label}
              className="h-full w-full object-cover transition-all duration-300"
              style={{ filter: activeFilter.cssFilter }}
            />
            <div className="pointer-events-none absolute inset-0 bg-gradient-to-b from-black/35 via-transparent to-black/55" />
          </div>
        )}

        {/* Subtle 3x3 Booth Composition Grid */}
        <div className="pointer-events-none absolute inset-0 z-10 grid grid-cols-3 grid-rows-3 opacity-20">
          {Array.from({ length: 9 }).map((_, idx) => (
            <div key={idx} className="border-[0.5px] border-white/40" />
          ))}
        </div>

        {/* Landscape Framing Pill inside horizontal viewfinder */}
        {isLandscape && !isShooting && !isRecordingVideo && (
          <div className="neo-card-sm neo-bg-accent-2 pointer-events-none absolute bottom-2.5 left-2.5 z-20 flex items-center gap-1 rounded-full px-2 py-0.5 font-mono text-[9px] font-bold tracking-wider">
            <RectangleHorizontal className="h-3 w-3" />
            NGANG 4:3 · {activeLayout.shortLabel}
          </div>
        )}
        </div>

        {/* Top Floating Controls Inside Viewfinder */}
        <div className="absolute inset-x-2.5 top-3 z-30 flex items-center justify-between gap-1.5">
          <div className="flex items-center gap-1.5">
            {/* Timer Button */}
            <button
              type="button"
              onClick={cycleTimer}
              disabled={isShooting || isRecordingVideo}
              className="neo-btn-sm flex items-center gap-1 rounded-full bg-[#FCF6EE] px-2.5 py-1 text-[10.5px] font-extrabold text-[#1A1A1A]"
            >
              <Timer className="h-3.5 w-3.5" />
              {timerSec === 0 ? 'Nhanh' : `${timerSec}s`}
            </button>

            {/* Orientation Toggle: Portrait vs Landscape */}
            <button
              type="button"
              onClick={toggleOrientation}
              disabled={isShooting || isRecordingVideo}
              className={`neo-btn-sm flex items-center gap-1 rounded-full px-2.5 py-1 text-[10.5px] font-extrabold text-[#1A1A1A] ${
                isLandscape ? 'neo-bg-accent' : 'bg-[#FCF6EE]'
              }`}
              title="Chuyển chụp Dọc / Ngang"
            >
              {isLandscape ? (
                <RectangleHorizontal className="h-3.5 w-3.5" />
              ) : (
                <RectangleVertical className="h-3.5 w-3.5" />
              )}
              {isLandscape ? 'Ngang' : 'Dọc'}
            </button>

            {/* Flash Mode Button */}
            <button
              type="button"
              onClick={cycleFlash}
              className={`neo-btn-sm flex items-center gap-1 rounded-full px-2 py-1 text-[10.5px] font-extrabold ${
                flashMode === 'off'
                  ? 'bg-white text-zinc-600'
                  : 'neo-bg-accent'
              }`}
              title="Chế độ đèn Flash / Vòng sáng"
              aria-label={`Đèn: ${flashMode === 'off' ? 'Tắt' : flashMode === 'ring' ? 'Vòng sáng' : 'Flash'}`}
            >
              {flashMode === 'off' ? (
                <ZapOff className="h-3.5 w-3.5" />
              ) : (
                <Zap className="h-3.5 w-3.5 fill-current" />
              )}
              <span className="hidden min-[400px]:inline">
                {flashMode === 'off' ? 'Tắt' : flashMode === 'ring' ? 'Sáng' : 'Flash'}
              </span>
            </button>

            {/* BTS Video Auto-Rec Toggle */}
            {captureMode === 'strip' && (
              <button
                type="button"
                onClick={() => setRecordBts((b) => !b)}
                className={`neo-btn-sm flex items-center gap-1 rounded-full px-2 py-1 text-[10.5px] font-extrabold ${
                  recordBts
                    ? 'bg-[#FF6B5B]'
                    : 'bg-white text-zinc-600'
                }`}
                title="Tự động quay video hậu trường trong lúc chụp"
                aria-pressed={recordBts}
              >
                <span
                  className={`h-1.5 w-1.5 rounded-full ${
                    recordBts ? 'animate-pulse bg-[#1A1A1A]' : 'bg-zinc-500'
                  }`}
                />
                BTS
              </button>
            )}
          </div>

          {/* Live Camera Toggle / Mirror */}
          <div className="flex items-center gap-1.5">
            {useLiveCamera && (
              <button
                type="button"
                onClick={() => setIsMirrored((m) => !m)}
                className="neo-btn-sm flex h-7.5 w-7.5 items-center justify-center rounded-full bg-[#FCF6EE] text-[#1A1A1A]"
                title="Lật gương camera"
                aria-label="Lật gương camera"
              >
                <RefreshCw className="h-3.5 w-3.5" />
              </button>
            )}
            <button
              type="button"
              onClick={toggleLiveCamera}
              aria-label="Camera thật"
              aria-pressed={useLiveCamera}
              className={`neo-btn-sm flex min-h-7.5 items-center gap-1 whitespace-nowrap rounded-full px-2 py-1 text-[10.5px] font-extrabold ${
                useLiveCamera ? 'neo-tag-lime' : 'neo-bg-accent-2'
              }`}
            >
              <Camera className="h-3.5 w-3.5" />
              <span className="hidden min-[375px]:inline">{useLiveCamera ? 'Cam thật' : 'Bật Cam'}</span>
            </button>
          </div>
        </div>

        {/* Daily Booth Prompt Chip (when idle) */}
        {!isShooting && !isRecordingVideo && !isLandscape && (
          <button
            type="button"
            onClick={() => setPromptIdx((i) => (i + 1) % DAILY_PROMPTS.length)}
            className="neo-btn-sm absolute left-3 right-3 top-13 z-30 flex items-center justify-between gap-2 rounded-xl bg-[#FCF6EE] px-2.5 py-1.5 text-left text-[10.5px]"
          >
            <span className="flex items-center gap-1.5 truncate">
              <Sparkles className="h-3.5 w-3.5 shrink-0" />
              <span className="truncate font-bold">{DAILY_PROMPTS[promptIdx]}</span>
            </span>
            <span className="neo-tag-lime shrink-0 rounded-full border border-[#1A1A1A] px-1.5 py-[1px] font-mono text-[8.5px] font-black">
              ĐỔI
            </span>
          </button>
        )}

        {/* Shot Progress Dots + Live REC Pill */}
        {(isShooting || isRecordingVideo) && (
          <div className="absolute inset-x-0 top-14 z-30 flex flex-col items-center gap-2">
            <div className="neo-card-sm flex items-center gap-2 rounded-full bg-[#FF6B5B] px-3.5 py-1.5 font-mono text-xs font-bold">
              <span className="h-2 w-2 animate-pulse rounded-full bg-[#1A1A1A]" />
              {isRecordingVideo
                ? `REC VIDEO 00:0${videoSeconds}`
                : `KHUNG ${Math.min(capturedPhotos.length + 1, totalNeededShots)}/${totalNeededShots}${
                    recordBts ? ' · REC BTS' : ''
                  }`}
            </div>

            {isShooting && (
              <div className="flex items-center gap-1.5">
                {Array.from({ length: totalNeededShots }).map((_, i) => (
                  <span
                    key={i}
                    className={`h-2 rounded-full transition-all ${
                      i < capturedPhotos.length
                        ? 'w-5 bg-[#FF4D3D]'
                        : i === capturedPhotos.length
                          ? 'w-5 animate-pulse bg-white'
                          : 'w-2 bg-white/35'
                    }`}
                  />
                ))}
              </div>
            )}
          </div>
        )}

        {/* Big Countdown Number Overlay */}
        {countdown !== null && (
          <div className="pointer-events-none absolute inset-0 z-30 flex items-center justify-center">
            <span className="font-display text-[92px] font-extrabold text-white drop-shadow-[4px_4px_0px_#1A1A1A]">
              {countdown}
            </span>
          </div>
        )}

        {/* Quick Caption Textfield Overlay inside Viewfinder */}
        {showCaptionInput && !isShooting && (
          <div className="absolute inset-x-3 bottom-14 z-30">
            <div className="neo-card flex items-center gap-2 rounded-xl px-3 py-2">
              <input
                type="text"
                maxLength={46}
                value={quickCaption}
                onChange={(e) => setQuickCaption(e.target.value)}
                placeholder="Nhập chữ in lên dải ảnh..."
                autoFocus
                className="min-w-0 flex-1 rounded bg-transparent text-xs font-bold placeholder-zinc-500 focus-visible:outline-2 focus-visible:outline-offset-2"
              />
              <button
                type="button"
                onClick={() => setShowCaptionInput(false)}
                className="neo-btn-sm neo-bg-accent rounded-full px-2.5 py-1 text-[10px] font-black"
              >
                Xong
              </button>
            </div>
          </div>
        )}

        {/* Quick Caption Toggle (Backdrop picker removed for leaner, lightweight capture) */}
        {!isShooting && !isRecordingVideo && (
          <button
            type="button"
            onClick={() => setShowCaptionInput((s) => !s)}
            className={`neo-btn-sm absolute bottom-3 right-3 z-30 flex items-center gap-1 rounded-full px-3 py-1 text-[10.5px] font-extrabold text-[#1A1A1A] ${
              quickCaption || showCaptionInput ? 'neo-tag-lime' : 'bg-[#FCF6EE]'
            }`}
          >
            <MessageSquareText className="h-3.5 w-3.5" />
            {quickCaption ? 'Đã nhập chữ' : 'Thêm chữ'}
          </button>
        )}

        {/* Captured Mini Thumbnails Film Strip Preview */}
        {capturedPhotos.length > 0 && (
          <div className="absolute bottom-3 left-3 z-30 flex items-center gap-1.5">
            {capturedPhotos.map((src, i) => (
              <img
                key={i}
                src={src}
                alt={`Cut ${i + 1}`}
                className="h-12 w-9 rounded-md border-2 border-white object-cover shadow-md"
              />
            ))}
          </div>
        )}

        {/* Camera error notice */}
        {cameraError && (
          <div className="neo-card-sm absolute inset-x-4 bottom-16 z-40 rounded-xl bg-[#FFE135] px-3 py-2 text-center text-[11px] font-bold" role="status">
            {cameraError}
          </div>
        )}

        {/* Shutter Flash Overlay */}
        {flashActive && (
          <div className="animate-shutter-flash pointer-events-none absolute inset-0 z-40 bg-white" />
        )}
      </div>

      {/* Bottom Minimal Controls: Filter + Layout + Tactile Shutter */}
      <div
        className={
          isDeviceLandscape
            ? 'flex w-[168px] shrink-0 flex-col justify-between px-2.5 py-2'
            : 'px-3 pb-2.5 pt-2.5'
        }
      >
        {/* Filter Rail */}
        <div className="no-scrollbar mb-1.5 flex items-center gap-1.5 overflow-x-auto p-1">
          {FILTER_PRESETS.map((f) => {
            const locked = f.isVip && !currentUser.isVip;
            const active = filterId === f.id;
            return (
              <button
                key={f.id}
                type="button"
                onClick={() => {
                  if (locked) {
                    onOpenVip();
                    return;
                  }
                  setFilterId(f.id);
                }}
                aria-pressed={active}
                className={`flex shrink-0 items-center gap-1.5 rounded-full border-[1.5px] border-[#1A1A1A] px-2.5 py-1 text-[10.5px] font-extrabold transition ${
                  active
                    ? 'neo-bg-accent shadow-[2px_2px_0px_#1A1A1A]'
                    : 'bg-white hover:bg-[#FCF6EE]'
                }`}
              >
                <span
                  className="h-2.5 w-2.5 rounded-full border border-[#1A1A1A]"
                  style={{ backgroundColor: f.swatchColor }}
                />
                {f.label}
                {f.isVip && <Crown className="h-2.5 w-2.5 text-[#1A1A1A]" />}
              </button>
            );
          })}
        </div>

        {/* Layout Rail (hidden in Video-only or Collab mode) */}
        {captureMode === 'strip' && !activeCollab && (
          <div className="no-scrollbar mb-2 flex items-center justify-center-safe gap-1.5 overflow-x-auto p-1">
            {LAYOUT_PRESETS.map((l) => {
              const locked = l.isVip && !currentUser.isVip;
              const active = layoutId === l.id;
              const effective = getEffectiveLayout(l.id, orientation);
              return (
                <button
                  key={l.id}
                  type="button"
                  disabled={isShooting}
                  onClick={() => {
                    if (locked) {
                      onOpenVip();
                      return;
                    }
                    setLayoutId(l.id);
                  }}
                  aria-pressed={active}
                  className={`flex shrink-0 items-center gap-1 rounded-lg border-[1.5px] border-[#1A1A1A] px-2.5 py-1 font-mono text-[10px] font-black transition ${
                    active
                      ? 'neo-bg-accent-2 shadow-[2px_2px_0px_#1A1A1A]'
                      : 'bg-[#FCF6EE]'
                  }`}
                >
                  {effective.shortLabel}
                  {l.isVip && <Crown className="h-2.5 w-2.5 text-[#1A1A1A]" />}
                </button>
              );
            })}
          </div>
        )}

        {/* Shutter Action Row */}
        <div
          className={`flex items-center justify-between ${
            isDeviceLandscape ? 'flex-col gap-3 py-1' : 'px-4'
          }`}
        >
          {/* Upload from Gallery */}
          <button
            type="button"
            disabled={isShooting || isRecordingVideo}
            onClick={() => fileInputRef.current?.click()}
            className="neo-btn flex h-11 w-11 flex-col items-center justify-center rounded-2xl bg-[#FCF6EE] text-[#1A1A1A] disabled:opacity-40"
            title="Chọn ảnh từ máy để ghép dải"
          >
            <ImagePlus className="h-5 w-5" />
          </button>
          <input
            ref={fileInputRef}
            type="file"
            accept="image/*"
            multiple
            onChange={handleUploadPhotos}
            className="hidden"
          />

          {/* Tactile Photobooth Shutter Button */}
          <button
            type="button"
            onClick={captureMode === 'strip' ? runAutoStripSession : toggleVideoRecording}
            disabled={captureMode === 'strip' && isShooting}
            aria-label={captureMode === 'strip' ? 'Chụp dải ảnh' : 'Quay video'}
            className="neo-btn flex h-[68px] w-[68px] items-center justify-center rounded-full bg-[#FCF6EE] p-1.5 disabled:opacity-80"
          >
            {captureMode === 'strip' ? (
              <span
                className={`h-full w-full rounded-full border-[2px] border-[#1A1A1A] transition ${
                  isShooting ? 'scale-90 bg-[#FF6B5B]' : 'neo-bg-accent'
                }`}
              />
            ) : (
              <span
                className={`border-[2px] border-[#1A1A1A] transition-all ${
                  isRecordingVideo
                    ? 'h-6.5 w-6.5 rounded-md bg-[#FF6B5B]'
                    : 'h-full w-full rounded-full bg-[#FF6B5B]'
                }`}
              />
            )}
          </button>

          {/* Mode Toggle: Photo Strip vs Video Booth */}
          <button
            type="button"
            disabled={isShooting || isRecordingVideo}
            onClick={() => setCaptureMode((m) => (m === 'strip' ? 'video' : 'strip'))}
            className={`neo-btn flex h-11 min-w-[46px] flex-col items-center justify-center rounded-2xl px-2 text-[9px] font-black text-[#1A1A1A] ${
              captureMode === 'video' ? 'bg-[#FF6B5B]' : 'neo-bg-accent-2'
            }`}
          >
            {captureMode === 'strip' ? (
              <>
                <Video className="h-4 w-4" />
                <span className="mt-0.5">QUAY</span>
              </>
            ) : (
              <>
                <Camera className="h-4 w-4" />
                <span className="mt-0.5">CHỤP</span>
              </>
            )}
          </button>
        </div>
      </div>
    </div>
  );
};
