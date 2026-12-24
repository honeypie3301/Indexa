import { useEffect, useLayoutEffect, useRef, useState } from 'react';
import { Check } from 'lucide-react';
import { clampMenuPosition } from '../contextMenuLayout';

export type ContextMenuEntry =
  | { type: 'separator' }
  | {
      type: 'item';
      label: string;
      hint?: string;
      checked?: boolean;
      disabled?: boolean;
      onSelect: () => void;
    };

interface ContextMenuProps {
  x: number;
  y: number;
  entries: ContextMenuEntry[];
  onClose: () => void;
}

export function ContextMenu({ x, y, entries, onClose }: ContextMenuProps) {
  const menuRef = useRef<HTMLDivElement>(null);
  const [activeIndex, setActiveIndex] = useState<number>(-1);

  useLayoutEffect(() => {
    const el = menuRef.current;
    if (!el) return;
    el.style.setProperty('--menu-x', `${x}px`);
    el.style.setProperty('--menu-y', `${y}px`);
    const rect = el.getBoundingClientRect();
    const clamped = clampMenuPosition(
      { x, y },
      { width: rect.width, height: rect.height },
      { width: window.innerWidth, height: window.innerHeight },
      8
    );
    el.style.setProperty('--menu-x', `${clamped.x}px`);
    el.style.setProperty('--menu-y', `${clamped.y}px`);
    el.focus();
  }, [x, y, entries]);

  useEffect(() => {
    const onPointerDown = (e: PointerEvent) => {
      if (menuRef.current && !menuRef.current.contains(e.target as Node)) {
        onClose();
      }
    };
    const onDismiss = () => onClose();
    const enabledIndices = entries
      .map((entry, idx) => (entry.type === 'item' && !entry.disabled ? idx : -1))
      .filter((idx) => idx >= 0);

    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        e.preventDefault();
        onClose();
        return;
      }
      if (enabledIndices.length === 0) return;

      if (e.key === 'ArrowDown') {
        e.preventDefault();
        setActiveIndex((prev) => {
          const pos = enabledIndices.indexOf(prev);
          return enabledIndices[(pos + 1) % enabledIndices.length];
        });
      } else if (e.key === 'ArrowUp') {
        e.preventDefault();
        setActiveIndex((prev) => {
          const pos = enabledIndices.indexOf(prev);
          return enabledIndices[(pos - 1 + enabledIndices.length) % enabledIndices.length];
        });
      } else if (e.key === 'Home') {
        e.preventDefault();
        setActiveIndex(enabledIndices[0]);
      } else if (e.key === 'End') {
        e.preventDefault();
        setActiveIndex(enabledIndices[enabledIndices.length - 1]);
      } else if (e.key === 'Enter' || e.key === ' ') {
        const entry = entries[activeIndex];
        if (entry && entry.type === 'item' && !entry.disabled) {
          e.preventDefault();
          entry.onSelect();
          onClose();
        }
      }
    };

    document.addEventListener('pointerdown', onPointerDown);
    document.addEventListener('keydown', onKeyDown);
    window.addEventListener('blur', onDismiss);
    window.addEventListener('resize', onDismiss);
    window.addEventListener('scroll', onDismiss, true);
    return () => {
      document.removeEventListener('pointerdown', onPointerDown);
      document.removeEventListener('keydown', onKeyDown);
      window.removeEventListener('blur', onDismiss);
      window.removeEventListener('resize', onDismiss);
      window.removeEventListener('scroll', onDismiss, true);
    };
  }, [entries, activeIndex, onClose]);

  return (
    <div
      ref={menuRef}
      role="menu"
      tabIndex={-1}
      className="no-print fixed left-[var(--menu-x)] top-[var(--menu-y)] z-50 min-w-[220px] max-w-[280px] border border-neutral-700 bg-black py-1 shadow-[0_12px_32px_rgba(0,0,0,0.85)] focus:outline-none select-none"
      onContextMenu={(e) => e.preventDefault()}
    >
      {entries.map((entry, idx) => {
        if (entry.type === 'separator') {
          return <div key={`sep-${idx}`} role="separator" className="my-1 h-px bg-neutral-800" />;
        }
        const isActive = activeIndex === idx;
        return (
          <button
            key={`${entry.label}-${idx}`}
            type="button"
            role="menuitem"
            disabled={entry.disabled}
            onMouseEnter={() => {
              if (!entry.disabled) setActiveIndex(idx);
            }}
            onClick={() => {
              if (entry.disabled) return;
              entry.onSelect();
              onClose();
            }}
            className={`w-full px-3 py-1.5 text-left text-xs flex items-center justify-between gap-4 transition-colors ${
              entry.disabled
                ? 'text-neutral-600 cursor-not-allowed'
                : isActive
                  ? 'bg-white text-black cursor-pointer'
                  : 'bg-black text-neutral-200 hover:bg-white hover:text-black cursor-pointer'
            }`}
          >
            <span className="flex items-center gap-2 min-w-0 truncate">
              <span className="w-3 shrink-0 flex items-center justify-center">
                {entry.checked ? <Check className="w-3 h-3" strokeWidth={2.5} /> : null}
              </span>
              <span className="truncate">{entry.label}</span>
            </span>
            {entry.hint ? (
              <span
                className={`font-mono text-[10px] shrink-0 ${
                  entry.disabled
                    ? 'text-neutral-700'
                    : isActive
                      ? 'text-neutral-700'
                      : 'text-neutral-500'
                }`}
              >
                {entry.hint}
              </span>
            ) : null}
          </button>
        );
      })}
    </div>
  );
}
