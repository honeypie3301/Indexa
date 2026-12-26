import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { ContextMenu, type ContextMenuEntry } from './components/ContextMenu';
import { DesktopInfoDialog } from './components/DesktopInfoDialog';
import { LandingView } from './components/LandingView';
import { ProxyDialog } from './components/ProxyDialog';
import { ReportDocument, type PreviewTone } from './components/ReportDocument';
import { WorkspaceView } from './components/WorkspaceView';
import { buildMarkdownReport, defaultReportBase, downloadTextFile } from './reportExport';
import type { RecentWorldRecord } from './recentWorlds';
import type { DiscoveredWorld } from './saveDiscovery';
import type { DroppedSavePayload } from './scanner/dropEntries';
import { isTauriApp, openExternalUrl } from './desktopBridge';
import type { GameId } from './games';
import { isDesktopBridge } from './scannerBridge';
import type { ResolvedMod } from './types';
import { useSaveScanner } from './useSaveScanner';

type Route = 'landing' | 'app';

const TONE_STORAGE_KEY = 'indexa_preview_tone';
const GAME_STORAGE_KEY = 'indexa_active_game';

function readInitialGame(): GameId {
  try {
    if (typeof localStorage !== 'undefined') {
      const saved = localStorage.getItem(GAME_STORAGE_KEY);
      if (saved === 'sims3') return 'sims3';
    }
  } catch {
    // Ignore storage access errors
  }
  return 'minecraft';
}

function readInitialTone(): PreviewTone {
  try {
    if (typeof localStorage !== 'undefined') {
      const saved = localStorage.getItem(TONE_STORAGE_KEY);
      if (saved === 'dark') return 'dark';
    }
  } catch {
    // Ignore storage access errors
  }
  return 'paper';
}

function readInitialRoute(): Route {
  if (typeof window === 'undefined') return 'landing';
  if (isTauriApp()) return 'app';
  const params = new URLSearchParams(window.location.search);
  if (params.get('autostart') === '1') return 'app';
  return window.location.hash.startsWith('#/app') ? 'app' : 'landing';
}

function setReactInputValue(el: HTMLInputElement, value: string): void {
  const setter = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value')?.set;
  setter?.call(el, value);
  el.dispatchEvent(new Event('input', { bubbles: true }));
}

export default function App() {
  const [route, setRoute] = useState<Route>(readInitialRoute);
  const [activeGame, setActiveGame] = useState<GameId>(readInitialGame);
  const [tone, setTone] = useState<PreviewTone>(readInitialTone);
  const [hideClientOnly, setHideClientOnly] = useState(false);
  const [selectedIds, setSelectedIds] = useState<Set<string>>(new Set());
  const [focusedModId, setFocusedModId] = useState<string | null>(null);
  const [proxyOpen, setProxyOpen] = useState(false);
  const [desktopInfoOpen, setDesktopInfoOpen] = useState(false);
  const [menuState, setMenuState] = useState<{
    x: number;
    y: number;
    entries: ContextMenuEntry[];
  } | null>(null);

  const folderInputRef = useRef<HTMLInputElement>(null);
  const zipInputRef = useRef<HTMLInputElement>(null);

  const {
    status,
    progress,
    scanResult,
    resolvedMods,
    errorMessage,
    recentWorlds,
    discoveredWorlds,
    proxyUrl,
    setProxyUrl,
    removeRecentWorld,
    clearRecentWorlds,
    clearDiscoveredWorlds,
    locateSavesFolder,
    startScan,
    reResolve,
    cancelScan,
    reset,
  } = useSaveScanner();

  useEffect(() => {
    const folderInput = folderInputRef.current;
    if (folderInput) {
      folderInput.setAttribute('webkitdirectory', '');
      folderInput.setAttribute('directory', '');
    }
  }, []);

  useEffect(() => {
    try {
      if (typeof localStorage !== 'undefined') {
        localStorage.setItem(GAME_STORAGE_KEY, activeGame);
      }
    } catch {
      // Ignore storage access errors
    }
  }, [activeGame]);

  useEffect(() => {
    try {
      if (typeof localStorage !== 'undefined') {
        localStorage.setItem(TONE_STORAGE_KEY, tone);
      }
    } catch {
      // Ignore storage access errors
    }
  }, [tone]);

  useEffect(() => {
    if (!isTauriApp()) return;
    const onLinkClick = (e: MouseEvent) => {
      const target = e.target as HTMLElement | null;
      const anchor = target?.closest('a[href]') as HTMLAnchorElement | null;
      if (!anchor) return;
      const href = anchor.getAttribute('href') ?? '';
      if (/^https?:\/\//i.test(href)) {
        e.preventDefault();
        openExternalUrl(href);
      }
    };
    document.addEventListener('click', onLinkClick);
    return () => document.removeEventListener('click', onLinkClick);
  }, []);

  useEffect(() => {
    if (isTauriApp()) return;
    const onHashChange = () => {
      if (window.location.hash.startsWith('#/app')) {
        setRoute('app');
      } else {
        setRoute('landing');
      }
    };
    window.addEventListener('hashchange', onHashChange);
    return () => window.removeEventListener('hashchange', onHashChange);
  }, []);

  const navigate = useCallback((next: Route) => {
    if (isTauriApp() && next === 'landing') return;
    setRoute(next);
    window.location.hash = next === 'app' ? '#/app' : '#/';
  }, []);

  const handleToggleSelectId = useCallback((id: string, checked: boolean) => {
    setSelectedIds((prev) => {
      const next = new Set(prev);
      if (checked) next.add(id);
      else next.delete(id);
      return next;
    });
  }, []);

  const handleRunDemo = useCallback(() => {
    setSelectedIds(new Set());
    setFocusedModId(null);
    void startScan({ kind: 'demo' });
  }, [startScan]);

  const handlePickFolder = useCallback(() => {
    if (isDesktopBridge()) {
      setSelectedIds(new Set());
      setFocusedModId(null);
      void startScan({ kind: activeGame === 'sims3' ? 'native-sims3' : 'native' });
      return;
    }
    folderInputRef.current?.click();
  }, [startScan, activeGame]);

  const handlePickZip = useCallback(() => {
    if (isTauriApp()) {
      setSelectedIds(new Set());
      setFocusedModId(null);
      void startScan({ kind: 'native-zip' });
      return;
    }
    zipInputRef.current?.click();
  }, [startScan]);

  const handleDropFiles = useCallback(
    (files: FileList) => {
      setSelectedIds(new Set());
      setFocusedModId(null);
      if (files.length === 1 && /\.zip$/i.test(files[0].name)) {
        void startScan({ kind: 'zip', file: files[0] });
      } else {
        void startScan({ kind: 'files', files });
      }
    },
    [startScan]
  );

  const handleDropPayload = useCallback(
    (payload: DroppedSavePayload) => {
      setSelectedIds(new Set());
      setFocusedModId(null);
      void startScan(payload);
    },
    [startScan]
  );

  const handleOpenRecentWorld = useCallback(
    (record: RecentWorldRecord) => {
      setSelectedIds(new Set());
      setFocusedModId(null);
      void startScan({ kind: 'recent', record });
    },
    [startScan]
  );

  const handleLocateSaves = useCallback(() => {
    void locateSavesFolder().then(({ useFallback }) => {
      if (useFallback) {
        folderInputRef.current?.click();
      }
    });
  }, [locateSavesFolder]);

  const handleOpenDiscoveredWorld = useCallback(
    (world: DiscoveredWorld) => {
      setSelectedIds(new Set());
      setFocusedModId(null);
      void startScan({ kind: 'discovered', world });
    },
    [startScan]
  );

  const visibleReportMods = useMemo(
    () => (hideClientOnly ? resolvedMods.filter((m) => m.environment !== 'client') : resolvedMods),
    [hideClientOnly, resolvedMods]
  );

  const openModRowContextMenu = useCallback(
    (e: React.MouseEvent, mod: ResolvedMod) => {
      e.preventDefault();
      e.stopPropagation();
      const isSelected = selectedIds.has(mod.id);
      const entries: ContextMenuEntry[] = [
        {
          type: 'item',
          label: 'Focus Mod Card',
          onSelect: () => {
            setFocusedModId(mod.id);
            document
              .getElementById(`mod-card-${mod.id}`)
              ?.scrollIntoView({ behavior: 'smooth', block: 'start' });
          },
        },
        {
          type: 'item',
          label: isSelected ? 'Deselect from Export' : 'Select for Export',
          onSelect: () => handleToggleSelectId(mod.id, !isSelected),
        },
        { type: 'separator' },
        {
          type: 'item',
          label: 'Copy Mod ID',
          onSelect: () => {
            void navigator.clipboard?.writeText(mod.id);
          },
        },
        {
          type: 'item',
          label: 'Copy Modrinth URL',
          disabled: !mod.modrinth,
          onSelect: () => {
            if (mod.modrinth) void navigator.clipboard?.writeText(mod.modrinth.url);
          },
        },
        {
          type: 'item',
          label: 'Copy CurseForge URL',
          disabled: !mod.curseforge,
          onSelect: () => {
            if (mod.curseforge) void navigator.clipboard?.writeText(mod.curseforge.url);
          },
        },
      ];
      setMenuState({ x: e.clientX, y: e.clientY, entries });
    },
    [selectedIds, handleToggleSelectId]
  );

  useEffect(() => {
    const onContextMenu = (e: MouseEvent) => {
      e.preventDefault();
      const target = e.target as HTMLElement | null;

      if (target instanceof HTMLInputElement && target.type !== 'file') {
        const start = target.selectionStart ?? 0;
        const end = target.selectionEnd ?? 0;
        const hasSelection = end > start;
        const entries: ContextMenuEntry[] = [
          {
            type: 'item',
            label: 'Cut',
            hint: 'Ctrl+X',
            disabled: !hasSelection,
            onSelect: () => {
              const selectedText = target.value.slice(start, end);
              void navigator.clipboard?.writeText(selectedText);
              setReactInputValue(target, target.value.slice(0, start) + target.value.slice(end));
              target.setSelectionRange(start, start);
            },
          },
          {
            type: 'item',
            label: 'Copy',
            hint: 'Ctrl+C',
            disabled: !hasSelection,
            onSelect: () => {
              void navigator.clipboard?.writeText(target.value.slice(start, end));
            },
          },
          {
            type: 'item',
            label: 'Paste',
            hint: 'Ctrl+V',
            onSelect: () => {
              void navigator.clipboard?.readText().then((clip) => {
                if (typeof clip !== 'string') return;
                const next = target.value.slice(0, start) + clip + target.value.slice(end);
                setReactInputValue(target, next);
                const caret = start + clip.length;
                target.setSelectionRange(caret, caret);
              });
            },
          },
          { type: 'separator' },
          {
            type: 'item',
            label: 'Select All',
            hint: 'Ctrl+A',
            onSelect: () => {
              target.focus();
              target.select();
            },
          },
          {
            type: 'item',
            label: 'Clear',
            disabled: target.value.length === 0,
            onSelect: () => setReactInputValue(target, ''),
          },
        ];
        setMenuState({ x: e.clientX, y: e.clientY, entries });
        return;
      }

      if (route === 'landing') {
        setMenuState({
          x: e.clientX,
          y: e.clientY,
          entries: [
            { type: 'item', label: 'Open Web App', onSelect: () => navigate('app') },
            {
              type: 'item',
              label: 'Desktop Engine',
              onSelect: () => setDesktopInfoOpen(true),
            },
          ],
        });
        return;
      }

      const selectedText = window.getSelection()?.toString() ?? '';
      const entries: ContextMenuEntry[] = [];
      if (selectedText) {
        entries.push({
          type: 'item',
          label: 'Copy',
          hint: 'Ctrl+C',
          onSelect: () => {
            void navigator.clipboard?.writeText(selectedText);
          },
        });
        entries.push({ type: 'separator' });
      }
      if (scanResult) {
        entries.push(
          {
            type: 'item',
            label: 'Export Markdown',
            onSelect: () =>
              downloadTextFile(
                buildMarkdownReport(scanResult.metadata, visibleReportMods),
                `${defaultReportBase(scanResult.metadata)}.md`,
                'text/markdown;charset=utf-8'
              ),
          },
          { type: 'separator' },
          {
            type: 'item',
            label: tone === 'paper' ? 'Switch to Dark View' : 'Switch to Light View',
            onSelect: () => setTone((t) => (t === 'paper' ? 'dark' : 'paper')),
          },
          { type: 'separator' }
        );
      }
      entries.push(
        {
          type: 'item',
          label: 'Hide Client-Only',
          checked: hideClientOnly,
          onSelect: () => setHideClientOnly((prev) => !prev),
        },
        { type: 'separator' },
        { type: 'item', label: 'Load Demo World', onSelect: handleRunDemo },
        { type: 'item', label: 'Browse Folder…', onSelect: handlePickFolder },
        { type: 'item', label: 'Import .zip…', onSelect: handlePickZip },
        { type: 'item', label: 'Proxy Settings…', onSelect: () => setProxyOpen(true) }
      );
      setMenuState({ x: e.clientX, y: e.clientY, entries });
    };

    document.addEventListener('contextmenu', onContextMenu);
    return () => document.removeEventListener('contextmenu', onContextMenu);
  }, [
    route,
    scanResult,
    visibleReportMods,
    tone,
    hideClientOnly,
    navigate,
    handleRunDemo,
    handlePickFolder,
    handlePickZip,
  ]);

  return (
    <>
      <input
        ref={folderInputRef}
        type="file"
        multiple
        className="hidden"
        aria-hidden="true"
        tabIndex={-1}
        onChange={(e) => {
          if (e.target.files && e.target.files.length > 0) {
            handleDropFiles(e.target.files);
            e.target.value = '';
          }
        }}
      />
      <input
        ref={zipInputRef}
        type="file"
        accept=".zip"
        className="hidden"
        aria-hidden="true"
        tabIndex={-1}
        onChange={(e) => {
          if (e.target.files && e.target.files.length > 0) {
            handleDropFiles(e.target.files);
            e.target.value = '';
          }
        }}
      />

      {!isTauriApp() && route === 'landing' ? (
        <LandingView
          onOpenApp={() => navigate('app')}
          onOpenDesktopInfo={() => setDesktopInfoOpen(true)}
        />
      ) : (
        <WorkspaceView
          activeGame={activeGame}
          onChangeGame={setActiveGame}
          status={status}
          progress={progress}
          metadata={scanResult?.metadata ?? null}
          mods={resolvedMods}
          errorMessage={errorMessage}
          proxyUrl={proxyUrl}
          hideClientOnly={hideClientOnly}
          onToggleHideClientOnly={setHideClientOnly}
          tone={tone}
          onChangeTone={setTone}
          selectedIds={selectedIds}
          onToggleSelectId={handleToggleSelectId}
          onSetSelectedIds={setSelectedIds}
          focusedModId={focusedModId}
          onFocusMod={setFocusedModId}
          onReturnLanding={() => {
            if (isTauriApp()) {
              setSelectedIds(new Set());
              setFocusedModId(null);
              reset();
            } else {
              navigate('landing');
            }
          }}
          onOpenDesktopInfo={() => setDesktopInfoOpen(true)}
          onOpenProxySettings={() => setProxyOpen(true)}
          onRunDemo={handleRunDemo}
          onPickFolder={handlePickFolder}
          onPickZip={handlePickZip}
          onLocateSaves={handleLocateSaves}
          onDropPayload={handleDropPayload}
          recentWorlds={recentWorlds}
          onOpenRecentWorld={handleOpenRecentWorld}
          onRemoveRecentWorld={removeRecentWorld}
          onClearRecentWorlds={clearRecentWorlds}
          discoveredWorlds={discoveredWorlds}
          onOpenDiscoveredWorld={handleOpenDiscoveredWorld}
          onClearDiscoveredWorlds={clearDiscoveredWorlds}
          onCancelScan={cancelScan}
          onReResolve={() => void reResolve()}
          onModRowContextMenu={openModRowContextMenu}
        />
      )}

      {proxyOpen ? (
        <ProxyDialog
          proxyUrl={proxyUrl}
          onSave={setProxyUrl}
          onReResolve={() => void reResolve()}
          hasScan={Boolean(scanResult)}
          onClose={() => setProxyOpen(false)}
        />
      ) : null}

      {!isTauriApp() && desktopInfoOpen ? (
        <DesktopInfoDialog
          onOpenWebApp={() => navigate('app')}
          onClose={() => setDesktopInfoOpen(false)}
        />
      ) : null}

      {menuState ? (
        <ContextMenu
          x={menuState.x}
          y={menuState.y}
          entries={menuState.entries}
          onClose={() => setMenuState(null)}
        />
      ) : null}
    </>
  );
}
