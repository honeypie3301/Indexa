import { useEffect, useId, useRef, useState } from 'react';
import { Check, ChevronDown } from 'lucide-react';

interface SharpCheckboxProps {
  checked: boolean;
  onChange: (checked: boolean) => void;
  label?: string;
  ariaLabel?: string;
  bordered?: boolean;
  className?: string;
  disabled?: boolean;
}

export function SharpCheckbox({
  checked,
  onChange,
  label,
  ariaLabel,
  bordered = false,
  className = '',
  disabled = false,
}: SharpCheckboxProps) {
  const baseClass = bordered
    ? 'h-8 px-2.5 border border-neutral-800 bg-black text-xs text-neutral-200 hover:border-neutral-500 hover:text-white transition-colors whitespace-nowrap shrink-0 flex items-center gap-2 cursor-pointer select-none disabled:opacity-40 disabled:cursor-not-allowed'
    : 'inline-flex items-center gap-2 cursor-pointer select-none text-left disabled:opacity-40 disabled:cursor-not-allowed';

  return (
    <button
      type="button"
      role="checkbox"
      aria-checked={checked}
      aria-label={ariaLabel ?? label}
      disabled={disabled}
      onClick={(e) => {
        e.stopPropagation();
        onChange(!checked);
      }}
      className={`${baseClass} ${className}`}
    >
      <span
        className={`w-3.5 h-3.5 shrink-0 border flex items-center justify-center transition-colors ${
          checked
            ? 'border-white bg-white text-black'
            : 'border-neutral-600 bg-black text-transparent hover:border-neutral-300'
        }`}
      >
        <Check className="w-2.5 h-2.5" strokeWidth={3} />
      </span>
      {label ? <span>{label}</span> : null}
    </button>
  );
}

export interface SelectOption<T extends string = string> {
  value: T;
  label: string;
}

interface SharpSelectProps<T extends string = string> {
  value: T;
  onChange: (value: T) => void;
  options: SelectOption<T>[];
  size?: 'sm' | 'md';
  placement?: 'up' | 'down';
  align?: 'left' | 'right';
  ariaLabel: string;
  className?: string;
}

export function SharpSelect<T extends string = string>({
  value,
  onChange,
  options,
  size = 'sm',
  placement = 'down',
  align = 'left',
  ariaLabel,
  className = '',
}: SharpSelectProps<T>) {
  const [open, setOpen] = useState(false);
  const [activeIndex, setActiveIndex] = useState(0);
  const rootRef = useRef<HTMLDivElement>(null);
  const listboxId = useId();

  const selectedIndex = Math.max(
    0,
    options.findIndex((o) => o.value === value)
  );
  const selected = options[selectedIndex];

  useEffect(() => {
    if (!open) return;
    setActiveIndex(selectedIndex);
    const onPointerDown = (e: PointerEvent) => {
      if (rootRef.current && !rootRef.current.contains(e.target as Node)) {
        setOpen(false);
      }
    };
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        e.preventDefault();
        setOpen(false);
      } else if (e.key === 'ArrowDown') {
        e.preventDefault();
        setActiveIndex((prev) => (prev + 1) % options.length);
      } else if (e.key === 'ArrowUp') {
        e.preventDefault();
        setActiveIndex((prev) => (prev - 1 + options.length) % options.length);
      } else if (e.key === 'Home') {
        e.preventDefault();
        setActiveIndex(0);
      } else if (e.key === 'End') {
        e.preventDefault();
        setActiveIndex(options.length - 1);
      } else if (e.key === 'Enter' || e.key === ' ') {
        e.preventDefault();
        const opt = options[activeIndex];
        if (opt) {
          onChange(opt.value);
          setOpen(false);
        }
      }
    };
    document.addEventListener('pointerdown', onPointerDown);
    document.addEventListener('keydown', onKey);
    return () => {
      document.removeEventListener('pointerdown', onPointerDown);
      document.removeEventListener('keydown', onKey);
    };
  }, [open, activeIndex, options, onChange, selectedIndex]);

  const heightClass = size === 'md' ? 'h-8' : 'h-7';
  const placementClass = placement === 'up' ? 'bottom-full mb-1' : 'top-full mt-1';
  const alignClass = align === 'right' ? 'right-0' : 'left-0';

  return (
    <div ref={rootRef} className={`relative shrink-0 ${className}`}>
      <button
        type="button"
        aria-haspopup="listbox"
        aria-expanded={open}
        aria-controls={listboxId}
        aria-label={ariaLabel}
        onClick={() => setOpen((prev) => !prev)}
        className={`${heightClass} px-2.5 border bg-black font-mono text-[11px] text-neutral-200 flex items-center justify-between gap-2 transition-colors whitespace-nowrap w-full cursor-pointer ${
          open ? 'border-white text-white' : 'border-neutral-800 hover:border-neutral-500 hover:text-white'
        }`}
      >
        <span className="truncate">{selected?.label ?? ''}</span>
        <ChevronDown
          className={`w-3 h-3 text-neutral-500 shrink-0 transition-transform duration-150 ${
            open ? 'rotate-180 text-white' : ''
          }`}
          strokeWidth={1.7}
        />
      </button>
      {open ? (
        <ul
          id={listboxId}
          role="listbox"
          aria-label={ariaLabel}
          className={`absolute z-50 min-w-full w-max border border-neutral-700 bg-black py-0.5 ${placementClass} ${alignClass}`}
        >
          {options.map((opt, idx) => {
            const isSelected = opt.value === value;
            const isHighlighted = idx === activeIndex;
            return (
              <li key={opt.value} role="option" aria-selected={isSelected}>
                <button
                  type="button"
                  onMouseEnter={() => setActiveIndex(idx)}
                  onClick={() => {
                    onChange(opt.value);
                    setOpen(false);
                  }}
                  className={`w-full px-2.5 py-1.5 font-mono text-[11px] flex items-center justify-between gap-3 text-left transition-colors whitespace-nowrap cursor-pointer ${
                    isSelected
                      ? 'bg-white text-black font-medium'
                      : isHighlighted
                        ? 'bg-neutral-900 text-white'
                        : 'bg-black text-neutral-300'
                  }`}
                >
                  <span>{opt.label}</span>
                  {isSelected ? <Check className="w-3 h-3 shrink-0" strokeWidth={2.5} /> : null}
                </button>
              </li>
            );
          })}
        </ul>
      ) : null}
    </div>
  );
}
