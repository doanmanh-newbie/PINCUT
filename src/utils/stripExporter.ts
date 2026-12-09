import { getEffectiveLayout, getFilterPreset, getFramePreset } from '@/data/boothPresets';
import { PhotoStrip } from '@/types/booth';

function loadImage(src: string): Promise<HTMLImageElement> {
  return new Promise((resolve, reject) => {
    const img = new Image();
    img.crossOrigin = 'anonymous';
    img.onload = () => resolve(img);
    img.onerror = (err) => reject(err);
    img.src = src;
  });
}

function drawContainedImage(
  ctx: CanvasRenderingContext2D,
  img: HTMLImageElement,
  dx: number,
  dy: number,
  dw: number,
  dh: number
) {
  const scale = Math.min(dw / img.naturalWidth, dh / img.naturalHeight);
  const width = img.naturalWidth * scale;
  const height = img.naturalHeight * scale;
  ctx.drawImage(img, dx + (dw - width) / 2, dy + (dh - height) / 2, width, height);
}

export async function exportStripAsPng(strip: PhotoStrip, isVipUser: boolean): Promise<void> {
  const isLandscape = strip.orientation === 'landscape';
  const layout = getEffectiveLayout(strip.layout, strip.orientation ?? 'portrait');
  const frame = getFramePreset(strip.frame);
  const filter = getFilterPreset(strip.filter);

  // Load photos first so the outer frame matches the photos' natural aspect ratio (flush edge-to-edge, no cropping)
  const loadedPhotos = await Promise.all(
    strip.photos.slice(0, layout.shotCount).map((src) => loadImage(src).catch(() => null))
  );
  const firstImg = loadedPhotos.find(Boolean);
  const photoRatio =
    firstImg && firstImg.naturalWidth > 0 && firstImg.naturalHeight > 0
      ? firstImg.naturalHeight / firstImg.naturalWidth
      : isLandscape
        ? 3 / 4
        : 4 / 3;

  const scale = isVipUser ? 2 : 1.35;
  const pad = Math.round(28 * scale);
  const gap = Math.round(14 * scale);
  const footerHeight = Math.round((isLandscape ? 92 : 118) * scale);

  const cellW = isLandscape
    ? strip.layout === '1x4'
      ? Math.round(200 * scale)
      : strip.layout === '2x3'
        ? Math.round(230 * scale)
        : Math.round(280 * scale)
    : layout.cols === 1
      ? Math.round(260 * scale)
      : Math.round(220 * scale);
  const cellH = Math.round(cellW * photoRatio);

  const sprocketX = frame.hasSprockets && !isLandscape ? Math.round(26 * scale) : 0;
  const sprocketY = frame.hasSprockets && isLandscape ? Math.round(24 * scale) : 0;
  const width = pad * 2 + sprocketX * 2 + layout.cols * cellW + (layout.cols - 1) * gap;
  const height =
    pad * 2 + sprocketY * 2 + layout.rows * cellH + (layout.rows - 1) * gap + footerHeight;

  const canvas = document.createElement('canvas');
  canvas.width = width;
  canvas.height = height;
  const ctx = canvas.getContext('2d');
  if (!ctx) return;

  // Frame background
  if (strip.frame === 'vip-holo') {
    const grad = ctx.createLinearGradient(0, 0, width, height);
    grad.addColorStop(0, '#D9EEFF');
    grad.addColorStop(0.35, '#F8D4F0');
    grad.addColorStop(0.68, '#DFF8E7');
    grad.addColorStop(1, '#FFF0BF');
    ctx.fillStyle = grad;
    ctx.fillRect(0, 0, width, height);
  } else if (strip.frame === 'diner-checker') {
    const tile = Math.round(18 * scale);
    for (let y = 0; y < height; y += tile) {
      for (let x = 0; x < width; x += tile) {
        ctx.fillStyle = (x / tile + y / tile) % 2 === 0 ? '#18181B' : '#FFFFFF';
        ctx.fillRect(x, y, tile, tile);
      }
    }
    ctx.fillStyle = '#FFFFFF';
    ctx.fillRect(pad * 0.65, pad * 0.65, width - pad * 1.3, height - pad * 1.3);
  } else {
    ctx.fillStyle = frame.canvasBg;
    ctx.fillRect(0, 0, width, height);
  }

  // Film 35mm sprocket holes
  if (frame.hasSprockets) {
    ctx.fillStyle = '#FAF5EC';
    if (isLandscape) {
      const holeW = Math.round(18 * scale);
      const holeH = Math.round(12 * scale);
      const step = Math.round(34 * scale);
      for (let x = pad; x < width - pad; x += step) {
        ctx.beginPath();
        ctx.roundRect(x, Math.round(10 * scale), holeW, holeH, 3 * scale);
        ctx.roundRect(x, height - Math.round(10 * scale) - holeH, holeW, holeH, 3 * scale);
        ctx.fill();
      }
    } else {
      const holeW = Math.round(12 * scale);
      const holeH = Math.round(18 * scale);
      const step = Math.round(34 * scale);
      for (let y = pad; y < height - pad; y += step) {
        ctx.beginPath();
        ctx.roundRect(Math.round(10 * scale), y, holeW, holeH, 3 * scale);
        ctx.roundRect(width - Math.round(10 * scale) - holeW, y, holeW, holeH, 3 * scale);
        ctx.fill();
      }
    }
  }

  // Draw photos flush edge-to-edge inside matching cells
  loadedPhotos.forEach((img, idx) => {
    if (!img) return;
    const col = idx % layout.cols;
    const row = Math.floor(idx / layout.cols);
    const dx = pad + sprocketX + col * (cellW + gap);
    const dy = pad + sprocketY + row * (cellH + gap);

    ctx.save();
    ctx.filter = filter.cssFilter;
    drawContainedImage(ctx, img, dx, dy, cellW, cellH);
    ctx.restore();
  });

  // Footer caption & metadata
  const footerY = height - footerHeight + Math.round(30 * scale);
  ctx.fillStyle = frame.canvasText;
  ctx.textAlign = 'center';

  if (strip.caption.trim()) {
    ctx.font =
      strip.captionFont === 'hand'
        ? `600 ${Math.round(24 * scale)}px "Patrick Hand", cursive`
        : strip.captionFont === 'mono'
          ? `600 ${Math.round(16 * scale)}px "JetBrains Mono", monospace`
          : `700 ${Math.round(18 * scale)}px "Be Vietnam Pro", sans-serif`;
    ctx.fillText(strip.caption.slice(0, 42), width / 2, footerY);
  }

  if (strip.showDateStamp) {
    ctx.globalAlpha = 0.72;
    ctx.font = `600 ${Math.round(13 * scale)}px "JetBrains Mono", monospace`;
    ctx.fillText(
      `${strip.dateStamp}  ·  ${strip.locationStamp}`,
      width / 2,
      footerY + Math.round(30 * scale)
    );
    ctx.globalAlpha = 1;
  }

  // Subtle PINCUT brand mark (Free shows PINCUT BOOTH, VIP exports clean)
  if (!isVipUser) {
    ctx.globalAlpha = 0.5;
    ctx.font = `700 ${Math.round(11 * scale)}px "JetBrains Mono", monospace`;
    ctx.fillText('PINCUT PHOTOBOOTH', width / 2, height - Math.round(18 * scale));
    ctx.globalAlpha = 1;
  }

  const dataUrl = canvas.toDataURL('image/png');
  const link = document.createElement('a');
  link.download = `pincut-${strip.layout}-${Date.now()}.png`;
  link.href = dataUrl;
  link.click();
}

export async function exportBtsVideoClip(strip: PhotoStrip): Promise<boolean> {
  if (strip.recordedVideoUrl) {
    const a = document.createElement('a');
    a.href = strip.recordedVideoUrl;
    a.download = `pincut-bts-${Date.now()}.webm`;
    a.click();
    return true;
  }

  if (typeof MediaRecorder === 'undefined') return false;

  const frames = strip.btsFrames.length > 0 ? strip.btsFrames : strip.photos;
  const images = (await Promise.all(frames.map((src) => loadImage(src).catch(() => null)))).filter(
    Boolean
  ) as HTMLImageElement[];
  if (images.length === 0) return false;

  const isLandscape = strip.orientation === 'landscape';
  const canvas = document.createElement('canvas');
  canvas.width = isLandscape ? 960 : 720;
  canvas.height = isLandscape ? 720 : 960;
  const ctx = canvas.getContext('2d');
  if (!ctx) return false;

  const framePreset = getFramePreset(strip.frame);
  const filterPreset = getFilterPreset(strip.filter);

  const stream = canvas.captureStream(24);
  const chunks: BlobPart[] = [];
  const recorder = new MediaRecorder(stream, {
    mimeType: MediaRecorder.isTypeSupported('video/webm;codecs=vp9')
      ? 'video/webm;codecs=vp9'
      : 'video/webm',
  });

  recorder.ondataavailable = (e) => {
    if (e.data.size > 0) chunks.push(e.data);
  };

  return new Promise((resolve) => {
    recorder.onstop = () => {
      const blob = new Blob(chunks, { type: 'video/webm' });
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url;
      a.download = `pincut-bts-${Date.now()}.webm`;
      a.click();
      setTimeout(() => URL.revokeObjectURL(url), 4000);
      resolve(true);
    };

    recorder.start();
    let index = 0;
    const totalCycles = Math.max(images.length * 2, 6);

    const renderStep = () => {
      const img = images[index % images.length];
      ctx.fillStyle = framePreset.canvasBg;
      ctx.fillRect(0, 0, canvas.width, canvas.height);

      ctx.save();
      ctx.filter = filterPreset.cssFilter;
      if (isLandscape) {
        drawContainedImage(ctx, img, 48, 42, 864, 540);
      } else {
        drawContainedImage(ctx, img, 48, 56, 624, 760);
      }
      ctx.restore();

      ctx.fillStyle = framePreset.canvasText;
      ctx.textAlign = 'center';
      ctx.font = '700 22px "JetBrains Mono", monospace';
      ctx.fillText(
        `PINCUT BTS · ${strip.dateStamp}`,
        canvas.width / 2,
        isLandscape ? 635 : 875
      );
      if (strip.caption) {
        ctx.font = '500 24px "Patrick Hand", cursive';
        ctx.fillText(strip.caption.slice(0, 34), canvas.width / 2, isLandscape ? 678 : 915);
      }

      index += 1;
      if (index < totalCycles) {
        setTimeout(renderStep, 340);
      } else {
        setTimeout(() => recorder.stop(), 320);
      }
    };

    renderStep();
  });
}
