import React, { useCallback, useEffect, useRef, useState } from 'react';
import type { GameDefinition, GameId } from '../games';

interface GameDialPickerProps {
  games: readonly GameDefinition[];
  value: GameId;
  onChange: (gameId: GameId) => void;
}

/**
 * 1:1 iOS-style 3D cylinder wheel dial picker modeled directly on Backwoods-Wiki TitleDialPicker.
 * Dynamically renders any number of games from GAME_REGISTRY.
 */
export function GameDialPicker({ games, value, onChange }: GameDialPickerProps) {
  const initialIndex = Math.max(
    0,
    games.findIndex((g) => g.id === value)
  );
  const [position, setPosition] = useState<number>(initialIndex);
  const [selectedIndex, setSelectedIndex] = useState<number>(initialIndex);
  const [isDragging, setIsDragging] = useState<boolean>(false);

  const dragStartY = useRef<number>(0);
  const dragStartPos = useRef<number>(0);
  const positionRef = useRef<number>(initialIndex);
  const valueRef = useRef<GameId>(value);
  const animFrameId = useRef<number | null>(null);
  const isSettling = useRef<boolean>(false);
  const onChangeRef = useRef(onChange);
  const gamesRef = useRef(games);

  onChangeRef.current = onChange;
  gamesRef.current = games;
  positionRef.current = position;
  valueRef.current = value;

  const itemHeight = 44;
  const viewportHeight = 48;

  const maxIndex = Math.max(0, games.length - 1);
  const widestCh = Math.max(...games.map((g) => g.dialWidthCh), 6);

  const animateToTarget = useCallback((targetIndex: number, notifyParent = true) => {
    if (animFrameId.current !== null) {
      cancelAnimationFrame(animFrameId.current);
      animFrameId.current = null;
    }

    const clamped = Math.max(0, Math.min(gamesRef.current.length - 1, targetIndex));
    isSettling.current = true;

    const step = () => {
      const prev = positionRef.current;
      const diff = clamped - prev;
      if (Math.abs(diff) < 0.005) {
        isSettling.current = false;
        animFrameId.current = null;
        positionRef.current = clamped;
        setPosition(clamped);
        setSelectedIndex(clamped);
        const chosen = gamesRef.current[clamped];
        if (notifyParent && chosen && chosen.id !== valueRef.current) {
          onChangeRef.current(chosen.id);
        }
        return;
      }
      const next = prev + diff * 0.22;
      positionRef.current = next;
      setPosition(next);
      animFrameId.current = requestAnimationFrame(step);
    };

    animFrameId.current = requestAnimationFrame(step);
  }, []);

  // Only sync when the controlled `value` prop actually changes externally.
  useEffect(() => {
    const idx = gamesRef.current.findIndex((g) => g.id === value);
    if (idx < 0 || isDragging) return;
    if (Math.round(positionRef.current) !== idx) {
      animateToTarget(idx, false);
    } else if (selectedIndex !== idx) {
      setSelectedIndex(idx);
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [value]);

  const handleDragEnd = useCallback(() => {
    if (!isDragging) return;
    setIsDragging(false);
    const targetIndex = Math.max(
      0,
      Math.min(gamesRef.current.length - 1, Math.round(positionRef.current))
    );
    animateToTarget(targetIndex);
  }, [isDragging, animateToTarget]);

  const handlePointerDown = (clientY: number) => {
    if (animFrameId.current !== null) {
      cancelAnimationFrame(animFrameId.current);
      animFrameId.current = null;
    }
    isSettling.current = false;
    setIsDragging(true);
    dragStartY.current = clientY;
    dragStartPos.current = positionRef.current;
  };

  const handlePointerMove = useCallback(
    (clientY: number) => {
      if (!isDragging) return;
      const deltaY = clientY - dragStartY.current;
      const posDelta = -deltaY / itemHeight;
      const rawPos = dragStartPos.current + posDelta;

      let boundedPos = rawPos;
      if (rawPos < 0) {
        boundedPos = rawPos * 0.3;
      } else if (rawPos > maxIndex) {
        boundedPos = maxIndex + (rawPos - maxIndex) * 0.3;
      }
      setPosition(boundedPos);
    },
    [isDragging, maxIndex]
  );

  useEffect(() => {
    if (!isDragging) return;
    const onMove = (e: MouseEvent) => handlePointerMove(e.clientY);
    const onUp = () => handleDragEnd();
    window.addEventListener('mousemove', onMove);
    window.addEventListener('mouseup', onUp);
    return () => {
      window.removeEventListener('mousemove', onMove);
      window.removeEventListener('mouseup', onUp);
    };
  }, [isDragging, handlePointerMove, handleDragEnd]);

  useEffect(() => {
    return () => {
      if (animFrameId.current !== null) {
        cancelAnimationFrame(animFrameId.current);
      }
    };
  }, []);

  const handleWheel = (e: React.WheelEvent) => {
    e.preventDefault();
    if (isDragging) return;
    const delta = e.deltaY > 0 ? 1 : -1;
    const nextIndex = Math.max(0, Math.min(maxIndex, selectedIndex + delta));
    if (nextIndex !== selectedIndex) {
      animateToTarget(nextIndex);
    }
  };

  const handleKeyDown = (e: React.KeyboardEvent) => {
    if (e.key === 'ArrowDown' || e.key === 'ArrowRight') {
      e.preventDefault();
      animateToTarget(Math.min(maxIndex, selectedIndex + 1));
    } else if (e.key === 'ArrowUp' || e.key === 'ArrowLeft') {
      e.preventDefault();
      animateToTarget(Math.max(0, selectedIndex - 1));
    }
  };

  const clampedPos = Math.max(0, Math.min(maxIndex, position));
  const lowIdx = Math.floor(clampedPos);
  const highIdx = Math.min(maxIndex, lowIdx + 1);
  const frac = clampedPos - lowIdx;
  const lowW = games[lowIdx]?.dialWidthCh ?? widestCh;
  const highW = games[highIdx]?.dialWidthCh ?? lowW;
  const displayWidthCh = lowW + (highW - lowW) * frac;

  return (
    <span
      role="listbox"
      aria-label="Select game"
      tabIndex={0}
      onKeyDown={handleKeyDown}
      onMouseDown={(e) => {
        e.preventDefault();
        handlePointerDown(e.clientY);
      }}
      onTouchStart={(e) => {
        if (e.touches.length === 1) {
          handlePointerDown(e.touches[0].clientY);
        }
      }}
      onTouchMove={(e) => {
        if (isDragging && e.touches.length === 1) {
          handlePointerMove(e.touches[0].clientY);
        }
      }}
      onTouchEnd={handleDragEnd}
      onWheel={handleWheel}
      style={{
        height: `${viewportHeight}px`,
        width: `${displayWidthCh}ch`,
      }}
      className={`relative inline-flex items-center justify-center align-middle overflow-hidden select-none touch-none ${
        isDragging ? 'cursor-grabbing' : 'cursor-grab'
      }`}
      title="Scroll, drag, or click to switch game"
    >
      <span
        className="relative w-full h-full flex items-center justify-center"
        style={{ perspective: '400px', transformStyle: 'preserve-3d' }}
      >
        {games.map((game, idx) => {
          const offset = idx - position;
          const absOffset = Math.abs(offset);
          if (absOffset > 2.0) return null;

          const translateY = offset * itemHeight;
          const rotateX = -offset * 35;
          const scale = Math.max(0.7, 1 - absOffset * 0.15);
          const opacity = Math.max(0, 1 - absOffset * 0.85);
          const isCenter = absOffset < 0.35;

          return (
            <span
              key={game.id}
              role="option"
              aria-selected={idx === selectedIndex}
              onClick={(e) => {
                e.stopPropagation();
                if (!isDragging) {
                  if (idx !== selectedIndex) {
                    animateToTarget(idx);
                  } else if (games.length > 1) {
                    animateToTarget((idx + 1) % games.length);
                  }
                }
              }}
              style={{
                height: `${itemHeight}px`,
                transform: `translateY(${translateY}px) rotateX(${rotateX}deg) scale(${scale})`,
                opacity,
                zIndex: Math.round(10 - absOffset * 2),
              }}
              className={`absolute left-0 right-0 flex items-center justify-center whitespace-nowrap font-editorial font-normal tracking-[-0.02em] select-none transition-colors duration-75 ${
                isCenter ? 'text-white' : 'text-neutral-500'
              }`}
            >
              {game.label}
            </span>
          );
        })}
      </span>
    </span>
  );
}
