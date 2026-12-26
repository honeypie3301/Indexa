import { useEffect, useMemo, useRef, useState } from 'react';
import {
  ChevronDown,
  ChevronUp,
  Download,
  FileDown,
  FileText,
  FolderOpen,
  History,
  RefreshCw,
  Search,
  Settings,
  Upload,
  X,
} from 'lucide-react';
import { SharpCheckbox, SharpSelect, type SelectOption } from './Controls';
import { GameDialPicker } from './GameDialPicker';
import { ReportDocument, type PreviewTone } from './ReportDocument';
import { isTauriApp } from '../desktopBridge';
import { GAME_REGISTRY, getGameDefinition, type GameId } from '../games';
import type { RecentWorldRecord } from '../recentWorlds';
import type { DiscoveredWorld } from '../saveDiscovery';
import { captureDataTransferResolver, type DroppedSavePayload } from '../scanner/dropEntries';
import type { ModBucket, ResolvedMod, ScanMetadata, ScanProgressEvent } from '../types';
import {
  buildCsvReport,
  buildJsonReport,
  buildMarkdownReport,
  defaultReportBase,
  downloadTextFile,
} from '../reportExport';

type BucketFilter = 'all' | ModBucket;
type BatchFormat = 'markdown' | 'json' | 'csv';

interface WorkspaceViewProps {
  activeGame: GameId;
  onChangeGame: (game: GameId) => void;
  status: ScanProgressEvent['stage'];
  progress: ScanProgressEvent;
  metadata: ScanMetadata | null;
  mods: ResolvedMod[];
  errorMessage: string | null;
  proxyUrl: string;
  hideClientOnly: boolean;
  onToggleHideClientOnly: (next: boolean) => void;
  tone: PreviewTone;
  onChangeTone: (tone: PreviewTone) => void;
  selectedIds: Set<string>;
  onToggleSelectId: (id: string, checked: boolean) => void;
  onSetSelectedIds: (ids: Set<string>) => void;
  focusedModId: string | null;
  onFocusMod: (id: string | null) => void;
  onReturnLanding: () => void;
  onOpenDesktopInfo: () => void;
  onOpenProxySettings: () => void;
  onRunDemo: () => void;
  onPickFolder: () => void;
  onPickZip: () => void;
  onLocateSaves: () => void;
  onDropPayload: (payload: DroppedSavePayload) => void;
  recentWorlds: RecentWorldRecord[];
  onOpenRecentWorld: (record: RecentWorldRecord) => void;
  onRemoveRecentWorld: (id: string) => void;
  onClearRecentWorlds: () => void;
  discoveredWorlds: DiscoveredWorld[];
  onOpenDiscoveredWorld: (world: DiscoveredWorld) => void;
  onClearDiscoveredWorlds: () => void;
  onCancelScan: () => void;
  onReResolve: () => void;
  onModRowContextMenu: (e: React.MouseEvent, mod: ResolvedMod) => void;
}

const BUCKET_FILTER_OPTIONS: SelectOption<BucketFilter>[] = [
  { value: 'all', label: 'All Buckets' },
  { value: 'active', label: 'Active' },
  { value: 'historical_removed', label: 'Removed' },
  { value: 'required_dependency', label: 'Dependencies' },
  { value: 'unresolved', label: 'Unresolved' },
];

const BATCH_FORMAT_OPTIONS: SelectOption<BatchFormat>[] = [
  { value: 'markdown', label: 'Markdown' },
  { value: 'json', label: 'JSON' },
  { value: 'csv', label: 'CSV' },
];

const BUCKET_SHORT_LABEL: Record<ModBucket, string> = {
  active: 'ACTIVE',
  historical_removed: 'REMOVED',
  required_dependency: 'DEP',
  unresolved: 'UNRESOLVED',
};

export function WorkspaceView({
  activeGame,
  onChangeGame,
  status,
  progress,
  metadata,
  mods,
  errorMessage,
  proxyUrl,
  hideClientOnly,
  onToggleHideClientOnly,
  tone,
  onChangeTone,
  selectedIds,
  onToggleSelectId,
  onSetSelectedIds,
  focusedModId,
  onFocusMod,
  onReturnLanding,
  onOpenDesktopInfo,
  onOpenProxySettings,
  onRunDemo,
  onPickFolder,
  onPickZip,
  onLocateSaves,
  onDropPayload,
  recentWorlds,
  onOpenRecentWorld,
  onRemoveRecentWorld,
  onClearRecentWorlds,
  discoveredWorlds,
  onOpenDiscoveredWorld,
  onClearDiscoveredWorlds,
  onCancelScan,
  onReResolve,
  onModRowContextMenu,
}: WorkspaceViewProps) {
  const gameDef = getGameDefinition(activeGame);
  const [search, setSearch] = useState('');
  const [searchFocused, setSearchFocused] = useState(false);
  const [bucketFilter, setBucketFilter] = useState<BucketFilter>('all');
  const [batchFormat, setBatchFormat] = useState<BatchFormat>('markdown');
  const [paneWidth, setPaneWidth] = useState(320);
  const [footerExpanded, setFooterExpanded] = useState(false);
  const [isDragging, setIsDragging] = useState(false);
  const [recentMenuOpen, setRecentMenuOpen] = useState(false);
  const [savesMenuOpen, setSavesMenuOpen] = useState(false);
  const [notice, setNotice] = useState<string | null>(null);
  const [onlyFocused, setOnlyFocused] = useState(false);

  const splitRef = useRef<HTMLDivElement>(null);
  const dragCounter = useRef(0);
  const scrollerRef = useRef<HTMLDivElement>(null);
  const searchInputRef = useRef<HTMLInputElement>(null);
  const recentMenuRef = useRef<HTMLDivElement>(null);
  const savesMenuRef = useRef<HTMLDivElement>(null);

  const isScanning = status === 'metadata' || status === 'deep_mca' || status === 'resolving';

  const clientOnlyCount = useMemo(
    () => mods.filter((m) => m.environment === 'client').length,
    [mods]
  );

  const visibleMods = useMemo(() => {
    const q = search.trim().toLowerCase();
    return mods.filter((m) => {
      if (hideClientOnly && m.environment === 'client') return false;
      if (bucketFilter !== 'all' && m.bucket !== bucketFilter) return false;
      if (!q) return true;
      return (
        m.id.toLowerCase().includes(q) ||
        m.displayName.toLowerCase().includes(q) ||
        m.evidence.some(
          (ev) =>
            ev.location.toLowerCase().includes(q) ||
            ev.samples.some((s) => s.toLowerCase().includes(q))
        )
      );
    });
  }, [mods, hideClientOnly, bucketFilter, search]);

  const reportMods = useMemo(() => {
    if (onlyFocused && focusedModId) {
      const found = visibleMods.find((m) => m.id === focusedModId);
      return found ? [found] : visibleMods;
    }
    return visibleMods;
  }, [onlyFocused, focusedModId, visibleMods]);

  const allVisibleSelected =
    visibleMods.length > 0 && visibleMods.every((m) => selectedIds.has(m.id));
  const selectedVisibleMods = visibleMods.filter((m) => selectedIds.has(m.id));
  const exportTargetMods = selectedVisibleMods.length > 0 ? selectedVisibleMods : visibleMods;

  useEffect(() => {
    if (!notice) return;
    const t = setTimeout(() => setNotice(null), 3200);
    return () => clearTimeout(t);
  }, [notice]);

  useEffect(() => {
    const onKeyDown = (e: KeyboardEvent) => {
      if ((e.ctrlKey || e.metaKey) && !e.altKey && e.key.toLowerCase() === 'f') {
        e.preventDefault();
        setRecentMenuOpen(false);
        setSavesMenuOpen(false);
        const input = searchInputRef.current;
        if (input) {
          input.focus();
          input.select();
        }
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, []);

  useEffect(() => {
    if (!recentMenuOpen && !savesMenuOpen) return;
    const onPointerDown = (e: MouseEvent) => {
      if (recentMenuOpen && recentMenuRef.current && !recentMenuRef.current.contains(e.target as Node)) {
        setRecentMenuOpen(false);
      }
      if (savesMenuOpen && savesMenuRef.current && !savesMenuRef.current.contains(e.target as Node)) {
        setSavesMenuOpen(false);
      }
    };
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        setRecentMenuOpen(false);
        setSavesMenuOpen(false);
      }
    };
    window.addEventListener('mousedown', onPointerDown);
    window.addEventListener('keydown', onKeyDown);
    return () => {
      window.removeEventListener('mousedown', onPointerDown);
      window.removeEventListener('keydown', onKeyDown);
    };
  }, [recentMenuOpen, savesMenuOpen]);

  const handleToggleAll = (checked: boolean) => {
    const next = new Set(selectedIds);
    for (const m of visibleMods) {
      if (checked) next.add(m.id);
      else next.delete(m.id);
    }
    onSetSelectedIds(next);
  };

  const handleSelectMod = (mod: ResolvedMod) => {
    onFocusMod(mod.id);
    if (!onlyFocused) {
      const target = document.getElementById(`mod-card-${mod.id}`);
      if (target) {
        target.scrollIntoView({ behavior: 'smooth', block: 'start' });
      }
    }
  };

  const handleBatchExport = () => {
    if (!metadata || exportTargetMods.length === 0) return;
    const base = defaultReportBase(metadata);
    if (batchFormat === 'markdown') {
      downloadTextFile(
        buildMarkdownReport(metadata, exportTargetMods),
        `${base}.md`,
        'text/markdown;charset=utf-8'
      );
    } else if (batchFormat === 'json') {
      downloadTextFile(
        buildJsonReport(metadata, exportTargetMods),
        `${base}.json`,
        'application/json;charset=utf-8'
      );
    } else {
      downloadTextFile(
        buildCsvReport(exportTargetMods),
        `${base}.csv`,
        'text/csv;charset=utf-8'
      );
    }
    setNotice(`Exported ${exportTargetMods.length} mods as ${batchFormat.toUpperCase()}.`);
  };

  const startResize = (e: React.PointerEvent) => {
    e.preventDefault();
    const container = splitRef.current;
    if (!container) return;
    const rect = container.getBoundingClientRect();
    const onMove = (ev: PointerEvent) => {
      const maxW = Math.min(540, Math.max(250, rect.width - 340));
      const clamped = Math.min(Math.max(ev.clientX - rect.left, 250), maxW);
      setPaneWidth(clamped);
    };
    const onUp = () => {
      window.removeEventListener('pointermove', onMove);
      window.removeEventListener('pointerup', onUp);
    };
    window.addEventListener('pointermove', onMove);
    window.addEventListener('pointerup', onUp);
  };

  const handleSplitterKey = (e: React.KeyboardEvent) => {
    const containerWidth = splitRef.current?.getBoundingClientRect().width ?? 1200;
    const maxW = Math.min(540, Math.max(250, containerWidth - 340));
    if (e.key === 'ArrowLeft') {
      e.preventDefault();
      setPaneWidth((w) => Math.max(250, w - 20));
    } else if (e.key === 'ArrowRight') {
      e.preventDefault();
      setPaneWidth((w) => Math.min(maxW, w + 20));
    }
  };

  const handleDragEnter = (e: React.DragEvent) => {
    e.preventDefault();
    dragCounter.current += 1;
    setIsDragging(true);
  };
  const handleDragLeave = (e: React.DragEvent) => {
    e.preventDefault();
    dragCounter.current = Math.max(0, dragCounter.current - 1);
    if (dragCounter.current === 0) setIsDragging(false);
  };
  const handleDrop = (e: React.DragEvent) => {
    e.preventDefault();
    dragCounter.current = 0;
    setIsDragging(false);
    setRecentMenuOpen(false);
    const resolvePayload = captureDataTransferResolver(e.dataTransfer);
    void resolvePayload().then((payload) => {
      if (payload) {
        onDropPayload(payload);
      }
    });
  };

  const presentBuckets = useMemo(() => {
    const order: ModBucket[] = ['active', 'required_dependency', 'historical_removed', 'unresolved'];
    return order.filter((b) => reportMods.some((m) => m.bucket === b));
  }, [reportMods]);

  const bucketLabels: Record<ModBucket, string> = {
    active: 'Active',
    required_dependency: 'Deps',
    historical_removed: 'Removed',
    unresolved: 'Unresolved',
  };

  return (
    <div
      className="min-h-dvh md:h-dvh w-full bg-black text-white p-0 md:p-2 flex flex-col overflow-x-hidden"
      onDragEnter={handleDragEnter}
      onDragOver={(e) => e.preventDefault()}
      onDragLeave={handleDragLeave}
      onDrop={handleDrop}
    >
      <div
        className={`relative flex-1 min-h-0 flex flex-col border bg-black transition-colors duration-150 ${
          isDragging ? 'border-white' : 'border-neutral-800'
        }`}
      >
        <header className="border-b border-neutral-800 px-3 sm:px-5 py-2 flex flex-wrap items-center justify-between gap-2 bg-black shrink-0">
          <div className="flex items-center gap-4 min-w-0">
            <button
              type="button"
              onClick={onReturnLanding}
              className="font-editorial font-normal text-2xl leading-none text-white hover:text-neutral-300 transition-colors whitespace-nowrap shrink-0 cursor-pointer"
            >
              Indexa
            </button>
            <div className="flex items-center gap-3 border-l border-neutral-800 pl-3">
              {!isTauriApp() ? (
                <button
                  type="button"
                  onClick={onOpenDesktopInfo}
                  className="hidden sm:inline-block text-[11px] text-neutral-400 hover:text-white transition-colors whitespace-nowrap shrink-0 cursor-pointer"
                >
                  Desktop Engine
                </button>
              ) : null}
              <button
                type="button"
                onClick={onOpenProxySettings}
                className="text-[11px] text-neutral-400 hover:text-white transition-colors whitespace-nowrap shrink-0 inline-flex items-center gap-1 cursor-pointer"
              >
                <Settings className="w-3 h-3" strokeWidth={1.6} />
                <span>{proxyUrl ? 'Proxy Set' : 'Proxy'}</span>
              </button>
              {discoveredWorlds.length > 0 ? (
                <div ref={savesMenuRef} className="relative flex items-center">
                  <button
                    type="button"
                    onClick={() => {
                      setRecentMenuOpen(false);
                      setSavesMenuOpen((prev) => !prev);
                    }}
                    aria-expanded={savesMenuOpen}
                    aria-haspopup="menu"
                    className={`text-[11px] transition-colors whitespace-nowrap shrink-0 inline-flex items-center gap-1 cursor-pointer ${
                      savesMenuOpen ? 'text-white' : 'text-neutral-400 hover:text-white'
                    }`}
                  >
                    <FolderOpen className="w-3 h-3" strokeWidth={1.6} />
                    <span>Saves ({discoveredWorlds.length})</span>
                  </button>
                  {savesMenuOpen ? (
                    <div
                      role="menu"
                      aria-label="Detected saves"
                      className="absolute left-0 top-full mt-2 z-50 w-[330px] border border-neutral-700 bg-black shadow-[0_12px_32px_rgba(0,0,0,0.85)]"
                    >
                      <div className="px-3 py-1.5 border-b border-neutral-800 flex items-center justify-between gap-2">
                        <span className="font-mono text-[10px] uppercase tracking-[0.08em] text-neutral-500">
                          Detected Saves
                        </span>
                        <div className="flex items-center gap-2.5">
                          <button
                            type="button"
                            onClick={() => {
                              setSavesMenuOpen(false);
                              onLocateSaves();
                            }}
                            className="font-mono text-[10px] text-neutral-400 hover:text-white transition-colors cursor-pointer"
                          >
                            + Folder
                          </button>
                          <button
                            type="button"
                            onClick={() => {
                              onClearDiscoveredWorlds();
                              setSavesMenuOpen(false);
                            }}
                            className="font-mono text-[10px] text-neutral-500 hover:text-white transition-colors cursor-pointer"
                          >
                            Clear
                          </button>
                        </div>
                      </div>
                      <div className="divide-y divide-neutral-900 max-h-[280px] overflow-y-auto">
                        {discoveredWorlds.map((w) => (
                          <button
                            key={w.id}
                            type="button"
                            role="menuitem"
                            onClick={() => {
                              setSavesMenuOpen(false);
                              onOpenDiscoveredWorld(w);
                            }}
                            className="w-full px-3 py-2 text-left hover:bg-neutral-950 transition-colors cursor-pointer"
                          >
                            <div className="flex items-baseline gap-1.5 min-w-0">
                              <span className="text-xs font-medium text-neutral-200 truncate">
                                {w.levelName}
                              </span>
                              {w.folderName ? (
                                <span className="font-mono text-[10px] text-neutral-500 truncate">
                                  {w.folderName}
                                </span>
                              ) : null}
                            </div>
                            <div className="mt-0.5 font-mono text-[10px] text-neutral-500 truncate">
                              {w.mcVersion} · {w.launcherLabel}
                            </div>
                          </button>
                        ))}
                      </div>
                    </div>
                  ) : null}
                </div>
              ) : null}
              {recentWorlds.length > 0 ? (
                <div ref={recentMenuRef} className="relative flex items-center">
                  <button
                    type="button"
                    onClick={() => {
                      setSavesMenuOpen(false);
                      setRecentMenuOpen((prev) => !prev);
                    }}
                    aria-expanded={recentMenuOpen}
                    aria-haspopup="menu"
                    className={`text-[11px] transition-colors whitespace-nowrap shrink-0 inline-flex items-center gap-1 cursor-pointer ${
                      recentMenuOpen ? 'text-white' : 'text-neutral-400 hover:text-white'
                    }`}
                  >
                    <History className="w-3 h-3" strokeWidth={1.6} />
                    <span>Recent ({recentWorlds.length})</span>
                  </button>
                  {recentMenuOpen ? (
                    <div
                      role="menu"
                      aria-label="Recent worlds"
                      className="absolute left-0 top-full mt-2 z-50 w-[300px] border border-neutral-700 bg-black shadow-[0_12px_32px_rgba(0,0,0,0.85)]"
                    >
                      <div className="px-3 py-1.5 border-b border-neutral-800 flex items-center justify-between gap-2">
                        <span className="font-mono text-[10px] uppercase tracking-[0.08em] text-neutral-500">
                          Recent Worlds
                        </span>
                        <button
                          type="button"
                          onClick={() => {
                            onClearRecentWorlds();
                            setRecentMenuOpen(false);
                          }}
                          className="font-mono text-[10px] text-neutral-500 hover:text-white transition-colors cursor-pointer"
                        >
                          Clear
                        </button>
                      </div>
                      <div className="divide-y divide-neutral-900 max-h-[280px] overflow-y-auto">
                        {recentWorlds.map((rec) => (
                          <div
                            key={rec.id}
                            className="flex items-center justify-between gap-2 px-3 py-2 hover:bg-neutral-950 transition-colors"
                          >
                            <button
                              type="button"
                              role="menuitem"
                              onClick={() => {
                                setRecentMenuOpen(false);
                                onOpenRecentWorld(rec);
                              }}
                              className="flex-1 min-w-0 text-left cursor-pointer"
                            >
                              <div className="flex items-baseline gap-1.5 min-w-0">
                                <span className="text-xs font-medium text-neutral-200 hover:text-white truncate">
                                  {rec.levelName}
                                </span>
                                {rec.folderName ? (
                                  <span className="font-mono text-[10px] text-neutral-500 truncate">
                                    {rec.folderName}
                                  </span>
                                ) : null}
                              </div>
                              <div className="mt-0.5 font-mono text-[10px] text-neutral-500 truncate">
                                {rec.mcVersion} · {rec.loader} · {rec.modCount} mods
                              </div>
                            </button>
                            <button
                              type="button"
                              onClick={(e) => {
                                e.stopPropagation();
                                onRemoveRecentWorld(rec.id);
                              }}
                              aria-label={`Remove ${rec.levelName} from recent worlds`}
                              className="p-1 text-neutral-600 hover:text-white transition-colors shrink-0 cursor-pointer"
                            >
                              <X className="w-3 h-3" strokeWidth={1.6} />
                            </button>
                          </div>
                        ))}
                      </div>
                    </div>
                  ) : null}
                </div>
              ) : null}
            </div>
          </div>

          <div className="flex flex-wrap items-center gap-1.5">
            {isScanning ? (
              <button
                type="button"
                onClick={onCancelScan}
                className="h-8 px-2.5 border border-white bg-black text-xs text-white hover:bg-white hover:text-black transition-colors whitespace-nowrap shrink-0 flex items-center gap-1.5 cursor-pointer"
              >
                <X className="w-3.5 h-3.5" strokeWidth={1.6} />
                <span>Cancel Scan</span>
              </button>
            ) : metadata || gameDef.supportsDemo ? (
              <button
                type="button"
                onClick={metadata ? onReResolve : onRunDemo}
                className="h-8 px-2.5 border border-neutral-800 bg-black text-xs text-neutral-200 hover:border-neutral-500 hover:text-white transition-colors whitespace-nowrap shrink-0 flex items-center gap-1.5 cursor-pointer"
              >
                <RefreshCw className="w-3.5 h-3.5" strokeWidth={1.6} />
                <span>{metadata ? 'Re-resolve' : 'Demo World'}</span>
              </button>
            ) : null}
            <button
              type="button"
              onClick={onPickFolder}
              className="h-8 px-2.5 border border-neutral-800 bg-black text-xs text-neutral-200 hover:border-neutral-500 hover:text-white transition-colors whitespace-nowrap shrink-0 flex items-center gap-1.5 cursor-pointer"
            >
              <FolderOpen className="w-3.5 h-3.5" strokeWidth={1.6} />
              <span>Browse Folder</span>
            </button>
            <button
              type="button"
              onClick={onPickZip}
              className="h-8 px-2.5 border border-neutral-800 bg-black text-xs text-neutral-200 hover:border-neutral-500 hover:text-white transition-colors whitespace-nowrap shrink-0 flex items-center gap-1.5 cursor-pointer"
            >
              <FileDown className="w-3.5 h-3.5" strokeWidth={1.6} />
              <span>.zip</span>
            </button>
            <SharpCheckbox
              bordered
              checked={hideClientOnly}
              onChange={onToggleHideClientOnly}
              label={`Hide Client-Only (${clientOnlyCount})`}
            />
            <button
              type="button"
              disabled={!metadata || visibleMods.length === 0}
              onClick={() => {
                if (!metadata) return;
                downloadTextFile(
                  buildMarkdownReport(metadata, exportTargetMods),
                  `${defaultReportBase(metadata)}.md`,
                  'text/markdown;charset=utf-8'
                );
                setNotice('Exported Markdown report.');
              }}
              className="h-8 px-3 border border-white bg-white text-black text-xs font-medium hover:bg-neutral-200 disabled:opacity-40 disabled:cursor-not-allowed transition-colors whitespace-nowrap shrink-0 flex items-center gap-1.5 cursor-pointer"
            >
              <FileText className="w-3.5 h-3.5" strokeWidth={1.7} />
              <span>Export Markdown</span>
            </button>
          </div>
        </header>

        <div ref={splitRef} className="flex-1 min-h-0 flex flex-col md:flex-row overflow-hidden">
          <aside
            style={{ '--pane-w': `${paneWidth}px` } as React.CSSProperties}
            className="w-full md:w-[var(--pane-w)] shrink-0 border-b md:border-b-0 md:border-r border-neutral-800 flex flex-col min-h-[240px] max-h-[46vh] md:max-h-none md:min-h-0 bg-black"
          >
            <div className="p-2.5 border-b border-neutral-800 shrink-0 space-y-2">
              <div className="relative flex items-center">
                <Search
                  className="w-3.5 h-3.5 text-neutral-500 absolute left-2.5 pointer-events-none"
                  strokeWidth={1.6}
                />
                <input
                  ref={searchInputRef}
                  type="text"
                  value={search}
                  onChange={(e) => setSearch(e.target.value)}
                  onFocus={() => setSearchFocused(true)}
                  onBlur={() => setSearchFocused(false)}
                  onKeyDown={(e) => {
                    if (e.key === 'Escape') {
                      if (search) {
                        e.preventDefault();
                        setSearch('');
                      } else {
                        searchInputRef.current?.blur();
                      }
                    }
                  }}
                  placeholder="Filter mods, items, files…"
                  aria-label="Filter detected mods"
                  aria-keyshortcuts="Control+F"
                  className={`w-full h-8 pl-8 border border-neutral-800 bg-black text-xs text-white placeholder:text-neutral-600 focus:border-neutral-500 focus:outline-none ${
                    !searchFocused && !search ? 'pr-12' : 'pr-2.5'
                  }`}
                />
                {!searchFocused && !search ? (
                  <span className="pointer-events-none absolute right-2.5 font-mono text-[10px] text-neutral-600">
                    Ctrl+F
                  </span>
                ) : null}
              </div>
              <div className="flex items-center justify-between gap-2">
                <SharpSelect
                  value={bucketFilter}
                  onChange={setBucketFilter}
                  options={BUCKET_FILTER_OPTIONS}
                  ariaLabel="Filter by bucket"
                  className="w-[126px]"
                />
                <SharpCheckbox
                  checked={allVisibleSelected}
                  onChange={handleToggleAll}
                  disabled={visibleMods.length === 0}
                  label={
                    selectedVisibleMods.length > 0
                      ? `${selectedVisibleMods.length} selected`
                      : 'Select all'
                  }
                  className="font-mono text-[10.5px] text-neutral-400 hover:text-white"
                />
              </div>
            </div>

            <div className="flex-1 min-h-0 overflow-y-auto divide-y divide-neutral-900">
              {visibleMods.length === 0 ? (
                <div className="p-4 text-center space-y-2.5">
                  <p className="text-xs text-neutral-500">
                    {metadata
                      ? 'No mods match your search or bucket filter.'
                      : gameDef.supportsDemo
                        ? 'Load a save folder, .zip archive, or Demo World to inspect detected mods.'
                        : 'Load a save folder to inspect detected mods and CC.'}
                  </p>
                  {metadata ? (
                    <button
                      type="button"
                      onClick={() => {
                        setSearch('');
                        setBucketFilter('all');
                        onToggleHideClientOnly(false);
                      }}
                      className="h-8 px-3 border border-neutral-700 bg-black font-mono text-[11px] text-white hover:bg-white hover:text-black transition-colors cursor-pointer"
                    >
                      Clear Filters
                    </button>
                  ) : gameDef.supportsDemo ? (
                    <button
                      type="button"
                      onClick={onRunDemo}
                      className="h-8 px-3 border border-neutral-700 bg-black font-mono text-[11px] text-white hover:bg-white hover:text-black transition-colors cursor-pointer"
                    >
                      Load Demo World
                    </button>
                  ) : null}
                </div>
              ) : (
                visibleMods.map((mod) => {
                  const isActive = focusedModId === mod.id;
                  const isSelected = selectedIds.has(mod.id);
                  const topLocation = mod.evidence[0]?.location ?? '—';
                  return (
                    <div
                      key={mod.id}
                      onContextMenu={(e) => onModRowContextMenu(e, mod)}
                      className={`cv-row flex items-start gap-2.5 px-3 py-2.5 transition-colors ${
                        isActive
                          ? 'bg-neutral-900 text-white'
                          : 'bg-black text-neutral-300 hover:bg-neutral-950 hover:text-white'
                      }`}
                    >
                      <div className="pt-0.5 shrink-0">
                        <SharpCheckbox
                          checked={isSelected}
                          onChange={(checked) => onToggleSelectId(mod.id, checked)}
                          ariaLabel={`Select ${mod.displayName}`}
                        />
                      </div>
                      <button
                        type="button"
                        onClick={() => handleSelectMod(mod)}
                        className="flex-1 min-w-0 text-left cursor-pointer"
                      >
                        <div className="flex items-start justify-between gap-2">
                          <span className="text-[12.5px] font-medium leading-snug line-clamp-2">
                            {mod.displayName}
                          </span>
                          <span className="font-mono text-[11px] text-neutral-500 tabular-nums shrink-0 mt-0.5">
                            {mod.totalHits}
                          </span>
                        </div>
                        <div className="mt-1.5 flex items-center justify-between gap-2 font-mono text-[10.5px] text-neutral-500">
                          <span className="truncate">{topLocation}</span>
                          <span className="shrink-0 tabular-nums">
                            {mod.detectedVersion ?? 'unversioned'}
                          </span>
                        </div>
                        <div className="mt-1 flex items-center gap-2 font-mono text-[10px]">
                          <span className="uppercase tracking-[0.08em] text-neutral-400">
                            {BUCKET_SHORT_LABEL[mod.bucket]}
                          </span>
                          {mod.environment === 'client' ? (
                            <span className="text-neutral-500">CLIENT</span>
                          ) : null}
                          {mod.modrinth ? (
                            <span className="text-neutral-300">MR</span>
                          ) : null}
                          {mod.curseforge ? (
                            <span className="text-neutral-300">CF</span>
                          ) : null}
                        </div>
                      </button>
                    </div>
                  );
                })
              )}
            </div>

            {visibleMods.length > 0 ? (
              <div className="p-2 border-t border-neutral-800 bg-black shrink-0 flex items-center gap-1.5">
                <SharpSelect
                  value={batchFormat}
                  onChange={setBatchFormat}
                  options={BATCH_FORMAT_OPTIONS}
                  placement="up"
                  ariaLabel="Batch export format"
                  className="w-[122px]"
                />
                <button
                  type="button"
                  onClick={handleBatchExport}
                  className="flex-1 h-7 px-2 border border-neutral-700 bg-black font-mono text-[11px] text-white hover:bg-white hover:text-black transition-colors flex items-center justify-center gap-1.5 whitespace-nowrap truncate cursor-pointer"
                >
                  <Download className="w-3 h-3 shrink-0" strokeWidth={1.6} />
                  <span className="truncate">Export {exportTargetMods.length}</span>
                </button>
              </div>
            ) : null}
          </aside>

          <div
            role="separator"
            aria-orientation="vertical"
            aria-label="Resize mod list sidebar"
            tabIndex={0}
            onPointerDown={startResize}
            onKeyDown={handleSplitterKey}
            className="hidden md:flex w-[5px] shrink-0 -mx-[2px] z-10 cursor-col-resize items-center justify-center group hover:bg-neutral-800/70 transition-colors"
          >
            <div className="w-px h-full bg-transparent group-hover:bg-neutral-500" />
          </div>

          <main className="flex-1 min-w-0 min-h-0 flex flex-col bg-[#0a0a0a]">
            <div className="border-b border-neutral-800 bg-black px-3 sm:px-5 py-2 flex items-center justify-between gap-4 shrink-0">
              <div className="flex items-center gap-2">
                <div className="flex border border-neutral-800">
                  <button
                    type="button"
                    onClick={() => onChangeTone('paper')}
                    className={`h-7 px-2.5 text-[11px] transition-colors whitespace-nowrap cursor-pointer ${
                      tone === 'paper'
                        ? 'bg-white text-black font-medium'
                        : 'bg-black text-neutral-400 hover:text-white'
                    }`}
                  >
                    Light View
                  </button>
                  <button
                    type="button"
                    onClick={() => onChangeTone('dark')}
                    className={`h-7 px-2.5 text-[11px] border-l border-neutral-800 transition-colors whitespace-nowrap cursor-pointer ${
                      tone === 'dark'
                        ? 'bg-white text-black font-medium'
                        : 'bg-black text-neutral-400 hover:text-white'
                    }`}
                  >
                    Dark View
                  </button>
                </div>
              </div>
            </div>

            {!metadata ? (
              <div className="relative flex-1 flex flex-col items-center justify-center p-8 text-center bg-black overflow-y-auto">
                <div className="pointer-events-none absolute inset-0 bg-quota-pattern opacity-60" />
                <div className="relative z-10 w-full max-w-md space-y-4 my-auto">
                  <h2 className="font-editorial font-normal text-3xl sm:text-4xl tracking-[-0.02em] text-white inline-flex items-center justify-center gap-2 flex-wrap">
                    {errorMessage ? (
                      'Unable to Read Save'
                    ) : (
                      <>
                        <span>Drop a</span>
                        <GameDialPicker
                          games={GAME_REGISTRY}
                          value={activeGame}
                          onChange={onChangeGame}
                        />
                        <span>Save</span>
                      </>
                    )}
                  </h2>
                  <p className="text-xs sm:text-sm leading-relaxed text-neutral-400">
                    {errorMessage ? errorMessage : gameDef.emptySubtitle}
                  </p>
                  {!errorMessage && gameDef.warningNote ? (
                    <div className="border border-neutral-800 bg-neutral-950 px-3 py-2 text-left text-[11px] leading-relaxed text-neutral-400">
                      <span className="font-mono uppercase tracking-[0.08em] text-neutral-300 mr-1.5">
                        Note:
                      </span>
                      {gameDef.warningNote}
                    </div>
                  ) : null}
                  <div className="flex flex-wrap items-center justify-center gap-2 pt-1">
                    <button
                      type="button"
                      onClick={onPickFolder}
                      className="h-9 px-4 border border-white bg-white text-black text-xs font-medium hover:bg-neutral-200 transition-colors cursor-pointer"
                    >
                      {gameDef.browseLabel}
                    </button>
                    <button
                      type="button"
                      onClick={onLocateSaves}
                      className="h-9 px-3.5 border border-neutral-700 bg-black text-white text-xs hover:bg-white hover:text-black transition-colors cursor-pointer"
                    >
                      Locate Saves
                    </button>
                    <button
                      type="button"
                      onClick={onPickZip}
                      className="h-9 px-3.5 border border-neutral-700 bg-black text-white text-xs hover:bg-white hover:text-black transition-colors cursor-pointer"
                    >
                      Import .zip
                    </button>
                    {gameDef.supportsDemo ? (
                      <button
                        type="button"
                        onClick={onRunDemo}
                        className="h-9 px-3.5 border border-neutral-800 bg-black text-neutral-200 text-xs hover:border-neutral-500 hover:text-white transition-colors cursor-pointer"
                      >
                        Demo World
                      </button>
                    ) : null}
                  </div>
                  {discoveredWorlds.length > 0 ? (
                    <div className="pt-3 w-full text-left">
                      <div className="mb-1.5 flex items-center justify-between gap-2">
                        <span className="font-mono text-[10px] uppercase tracking-[0.08em] text-neutral-500">
                          Detected Saves ({discoveredWorlds.length})
                        </span>
                        <div className="flex items-center gap-3">
                          <button
                            type="button"
                            onClick={onLocateSaves}
                            className="font-mono text-[10px] text-neutral-400 hover:text-white transition-colors cursor-pointer"
                          >
                            + Folder
                          </button>
                          <button
                            type="button"
                            onClick={onClearDiscoveredWorlds}
                            className="font-mono text-[10px] text-neutral-500 hover:text-white transition-colors cursor-pointer"
                          >
                            Clear
                          </button>
                        </div>
                      </div>
                      <div className="border border-neutral-800 bg-black divide-y divide-neutral-900 max-h-[210px] overflow-y-auto">
                        {discoveredWorlds.map((w) => (
                          <button
                            key={w.id}
                            type="button"
                            onClick={() => onOpenDiscoveredWorld(w)}
                            className="w-full px-3 py-2 text-left hover:bg-neutral-950 transition-colors cursor-pointer"
                          >
                            <div className="flex items-baseline gap-2 min-w-0">
                              <span className="text-xs font-medium text-neutral-200 hover:text-white truncate">
                                {w.levelName}
                              </span>
                              {w.folderName ? (
                                <span className="font-mono text-[10.5px] text-neutral-500 truncate">
                                  {w.folderName}
                                </span>
                              ) : null}
                            </div>
                            <div className="mt-0.5 font-mono text-[10.5px] text-neutral-500 truncate">
                              {w.mcVersion} · {w.launcherLabel}
                            </div>
                          </button>
                        ))}
                      </div>
                    </div>
                  ) : null}
                  {recentWorlds.length > 0 ? (
                    <div className="pt-3 w-full text-left">
                      <div className="mb-1.5 flex items-center justify-between gap-2">
                        <span className="font-mono text-[10px] uppercase tracking-[0.08em] text-neutral-500">
                          Recent Worlds
                        </span>
                        <button
                          type="button"
                          onClick={onClearRecentWorlds}
                          className="font-mono text-[10px] text-neutral-500 hover:text-white transition-colors cursor-pointer"
                        >
                          Clear
                        </button>
                      </div>
                      <div className="border border-neutral-800 bg-black divide-y divide-neutral-900">
                        {recentWorlds.map((rec) => (
                          <div
                            key={rec.id}
                            className="flex items-center justify-between gap-2 px-3 py-2 hover:bg-neutral-950 transition-colors"
                          >
                            <button
                              type="button"
                              onClick={() => onOpenRecentWorld(rec)}
                              className="flex-1 min-w-0 text-left cursor-pointer"
                            >
                              <div className="flex items-baseline gap-2 min-w-0">
                                <span className="text-xs font-medium text-neutral-200 hover:text-white truncate">
                                  {rec.levelName}
                                </span>
                                {rec.folderName ? (
                                  <span className="font-mono text-[10.5px] text-neutral-500 truncate">
                                    {rec.folderName}
                                  </span>
                                ) : null}
                              </div>
                              <div className="mt-0.5 font-mono text-[10.5px] text-neutral-500 truncate">
                                {rec.mcVersion} · {rec.loader} · {rec.modCount} mods
                              </div>
                            </button>
                            <button
                              type="button"
                              onClick={() => onRemoveRecentWorld(rec.id)}
                              aria-label={`Remove ${rec.levelName} from recent worlds`}
                              className="p-1 text-neutral-600 hover:text-white transition-colors shrink-0 cursor-pointer"
                            >
                              <X className="w-3.5 h-3.5" strokeWidth={1.6} />
                            </button>
                          </div>
                        ))}
                      </div>
                    </div>
                  ) : null}
                </div>
              </div>
            ) : (
              <div
                ref={scrollerRef}
                className={`flex-1 min-h-0 overflow-y-auto px-5 py-5 sm:px-8 sm:py-6 ${
                  tone === 'paper' ? 'bg-white paper-scrollbar' : 'bg-black'
                }`}
              >
                <div
                  className={`mb-4 w-full flex flex-wrap items-center justify-between gap-2 text-[11px] font-mono ${
                    tone === 'paper' ? 'text-neutral-600' : 'text-neutral-500'
                  }`}
                >
                  <div className="flex flex-wrap items-center gap-2">
                    <span>{tone === 'paper' ? 'Light view' : 'Dark view'}</span>
                    {presentBuckets.length > 0 ? (
                      <span className="flex flex-wrap items-center gap-1.5">
                        {presentBuckets.map((b, i) => (
                          <span key={b} className="inline-flex items-center gap-1.5">
                            {i === 0 ? (
                              <span className={tone === 'paper' ? 'text-neutral-400' : 'text-neutral-700'}>·</span>
                            ) : (
                              <span className={tone === 'paper' ? 'text-neutral-400' : 'text-neutral-700'}>/</span>
                            )}
                            <button
                              type="button"
                              onClick={() => {
                                setOnlyFocused(false);
                                document
                                  .getElementById(`section-${b}`)
                                  ?.scrollIntoView({ behavior: 'smooth', block: 'start' });
                              }}
                              className={`underline underline-offset-2 cursor-pointer ${
                                tone === 'paper'
                                  ? 'text-neutral-800 hover:text-black'
                                  : 'text-neutral-300 hover:text-white'
                              }`}
                            >
                              {bucketLabels[b]}
                            </button>
                          </span>
                        ))}
                      </span>
                    ) : null}
                  </div>
                  <div className="flex items-center gap-3">
                    {focusedModId ? (
                      <button
                        type="button"
                        onClick={() => setOnlyFocused((prev) => !prev)}
                        className={`underline underline-offset-2 cursor-pointer ${
                          tone === 'paper'
                            ? 'text-neutral-800 hover:text-black'
                            : 'text-neutral-300 hover:text-white'
                        }`}
                      >
                        {onlyFocused ? 'Show full report' : 'Focus selected'}
                      </button>
                    ) : null}
                    <span>{isScanning ? progress.message : 'Everything runs locally'}</span>
                  </div>
                </div>

                {isScanning && progress.filesTotal > 0 ? (
                  <div className="w-full mb-3">
                    <div className={`h-px w-full overflow-hidden ${tone === 'paper' ? 'bg-neutral-200' : 'bg-neutral-800'}`}>
                      <div
                        className={`h-full transition-transform duration-150 origin-left ${tone === 'paper' ? 'bg-black' : 'bg-white'}`}
                        style={{
                          transform: `scaleX(${Math.min(
                            1,
                            Math.max(0.05, progress.filesDone / progress.filesTotal)
                          )})`,
                        }}
                      />
                    </div>
                  </div>
                ) : null}

                <ReportDocument
                  metadata={metadata}
                  mods={reportMods}
                  tone={tone}
                  focusedModId={focusedModId}
                />
              </div>
            )}
          </main>
        </div>

        {isDragging ? (
          <div className="pointer-events-none absolute inset-0 z-40 bg-black/85 border border-white flex flex-col items-center justify-center p-6 text-center">
            <Upload className="w-6 h-6 text-white mb-3" strokeWidth={1.5} />
            <p className="text-sm font-medium tracking-wide text-white">
              Drop save folder or .zip archive
            </p>
            <p className="mt-1 font-mono text-[11px] text-neutral-400">
              Strict binary NBT &amp; .mca scanning runs locally in your browser
            </p>
          </div>
        ) : null}

        <footer className="border-t border-neutral-800 bg-black shrink-0">
          {footerExpanded ? (
            <div className="px-3 sm:px-4 py-2 border-b border-neutral-900 font-mono text-[11px] text-neutral-400 flex flex-wrap gap-x-5 gap-y-1">
              <span>Stage: {progress.stage}</span>
              <span>Files: {progress.filesDone}/{progress.filesTotal}</span>
              <span>Chunks: {progress.chunksScanned}</span>
              <span>Block Entities: {progress.blockEntitiesScanned}</span>
              <span>Elapsed: {progress.elapsedMs}ms</span>
              <span>CurseForge Proxy: {proxyUrl ? 'configured' : 'unset (Modrinth only)'}</span>
            </div>
          ) : null}
          <div className="px-3 sm:px-4 py-1.5 flex items-center justify-between gap-3 font-mono text-[11px] text-neutral-500">
            <span className={`truncate ${notice ? 'text-neutral-200' : ''}`}>
              {notice ??
                (metadata
                  ? `${metadata.levelName} · ${metadata.mcVersion} (${metadata.loader}) · ${progress.message}`
                  : progress.message)}
            </span>
            <button
              type="button"
              onClick={() => setFooterExpanded((prev) => !prev)}
              aria-label={footerExpanded ? 'Collapse scan details' : 'Expand scan details'}
              aria-expanded={footerExpanded}
              className="text-neutral-400 hover:text-white transition-colors shrink-0 cursor-pointer"
            >
              {footerExpanded ? (
                <ChevronDown className="w-3.5 h-3.5" strokeWidth={1.6} />
              ) : (
                <ChevronUp className="w-3.5 h-3.5" strokeWidth={1.6} />
              )}
            </button>
          </div>
        </footer>
      </div>
    </div>
  );
}
