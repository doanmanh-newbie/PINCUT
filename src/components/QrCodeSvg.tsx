import React, { useMemo } from 'react';

interface QrCodeSvgProps {
  seed: string;
  size?: number;
  fgColor?: string;
  bgColor?: string;
}

function hashString(str: string): number {
  let hash = 2166136261;
  for (let i = 0; i < str.length; i += 1) {
    hash ^= str.charCodeAt(i);
    hash = Math.imul(hash, 16777619);
  }
  return hash >>> 0;
}

export const QrCodeSvg: React.FC<QrCodeSvgProps> = ({
  seed,
  size = 164,
  fgColor = '#18181B',
  bgColor = '#FFFFFF',
}) => {
  const cells = useMemo(() => {
    const grid = 21;
    const matrix: boolean[][] = Array.from({ length: grid }, () => Array(grid).fill(false));

    const drawFinder = (r0: number, c0: number) => {
      for (let r = 0; r < 7; r += 1) {
        for (let c = 0; c < 7; c += 1) {
          const isOuter = r === 0 || r === 6 || c === 0 || c === 6;
          const isInner = r >= 2 && r <= 4 && c >= 2 && c <= 4;
          matrix[r0 + r][c0 + c] = isOuter || isInner;
        }
      }
    };

    drawFinder(0, 0);
    drawFinder(0, grid - 7);
    drawFinder(grid - 7, 0);

    let state = hashString(seed);
    for (let r = 0; r < grid; r += 1) {
      for (let c = 0; c < grid; c += 1) {
        const inTopLeft = r < 8 && c < 8;
        const inTopRight = r < 8 && c >= grid - 8;
        const inBottomLeft = r >= grid - 8 && c < 8;
        const inCenter = r >= 8 && r <= 12 && c >= 8 && c <= 12;
        if (inTopLeft || inTopRight || inBottomLeft || inCenter) continue;

        state = (Math.imul(state, 1664525) + 1013904223) >>> 0;
        matrix[r][c] = (state & 3) === 0 || (state & 7) === 1;
      }
    }

    return matrix;
  }, [seed]);

  const grid = 21;
  const cellSize = 100 / (grid + 2);

  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 100 100"
      className="block rounded-xl"
      role="img"
      aria-label={`QR Code ${seed}`}
    >
      <rect width="100" height="100" rx="8" fill={bgColor} />
      {cells.map((row, r) =>
        row.map((active, c) =>
          active ? (
            <rect
              key={`${r}-${c}`}
              x={(c + 1) * cellSize}
              y={(r + 1) * cellSize}
              width={cellSize * 0.92}
              height={cellSize * 0.92}
              rx={cellSize * 0.24}
              fill={fgColor}
            />
          ) : null
        )
      )}
      {/* Center brand emblem */}
      <rect x="40.5" y="40.5" width="19" height="19" rx="4.5" fill={bgColor} />
      <rect x="42.5" y="42.5" width="15" height="15" rx="3.5" fill="#FF4D3D" />
      <circle cx="50" cy="50" r="3.4" fill="#FFFFFF" />
    </svg>
  );
};
