import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { ContextMenu, type ContextMenuEntry } from './components/ContextMenu';
import { DesktopInfoDialog } from './components/DesktopInfoDialog';
import { LandingView } from './components/LandingView';
import { ProxyDialog } from './components/ProxyDialog';
import { ReportDocument, type PageSize, type PreviewTone } from './components/ReportDocument';
import { WorkspaceView } from './components/WorkspaceView';
import { buildMarkdownReport, downloadTextFile } from './reportExport';
import { isDesktopBridge } from './scannerBridge';
import type { ResolvedMod } from './types';
import { useSaveScanner } from './useSaveScanner';

type Route = 'landing' | 'app';

function readInitialRoute(): Route {
  if (typeof window === 'undefined') return 'landing';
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
  const [tone, setTone] = useState<PreviewTone>('paper');
  const [pageSize, setPageSize] = useState<PageSize>('letter');
  const [hideClientOnly, setHideClientOnly] = useState(false);
  const [pdfName, setPdfName] = useState('world-mod-report');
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
    proxyUrl,
    setProxyUrl,
    startScan,
    reResolve,
    cancelScan,
  } = useSaveScanner();

  useEffect(() => {
    const folderInput = folderInputRef.current;
    if (folderInput) {
      folderInput.setAttribute('webkitdirectory', '');
      folderInput.setAttribute('directory', '');
    }
  }, []);

  useEffect(() => {
    if (scanResult?.metadata.levelName) {
      const slug = scanResult.metadata.levelName
        .toLowerCase()
        .replace(/[^a-z0-9]+/g, '-')
        .replace(/^-|-$/g, '');
      if (slug) setPdfName(`${slug}-mods`);
    }
  }, [scanResult?.metadata.levelName]);

  useEffect(() => {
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
    setRoute(next);
    window.location.hash = next === 'app' ? '#/app' : '#/';
  }, []);

  const handleExportPdf = useCallback(() => {
    const styleId = 'indexa-print-page-rule';
    let styleEl = document.getElementById(styleId) as HTMLStyleElement | null;
    if (!styleEl) {
      styleEl = document.createElement('style');
      styleEl.id = styleId;
      document.head.appendChild(styleEl);
    }
    styleEl.textContent = `@page { size: ${pageSize}; margin: 14mm 14mm 16mm 14mm; }`;
    window.print();
  }, [pageSize]);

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
      void startScan({ kind: 'native' });
      return;
    }
    folderInputRef.current?.click();
  }, [startScan]);

  const handlePickZip = useCallback(() => {
    zipInputRef.current?.click();
  }, []);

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

  const printableMods = useMemo(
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
          { type: 'item', label: 'Export PDF', hint: 'Ctrl+P', onSelect: handleExportPdf },
          {
            type: 'item',
            label: 'Export Markdown',
            onSelect: () =>
              downloadTextFile(
                buildMarkdownReport(scanResult.metadata, printableMods),
                `${pdfName.trim() || scanResult.metadata.levelName}.md`,
                'text/markdown;charset=utf-8'
              ),
          },
          { type: 'separator' },
          {
            type: 'item',
            label: tone === 'paper' ? 'Switch to Dark View' : 'Switch to PDF Preview',
            onSelect: () => setTone((t) => (t === 'paper' ? 'dark' : 'paper')),
          },
          {
            type: 'item',
            label: 'Page Size: US Letter',
            checked: pageSize === 'letter',
            onSelect: () => setPageSize('letter'),
          },
          {
            type: 'item',
            label: 'Page Size: A4',
            checked: pageSize === 'a4',
            onSelect: () => setPageSize('a4'),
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
    printableMods,
    pdfName,
    tone,
    pageSize,
    hideClientOnly,
    navigate,
    handleExportPdf,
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

      {route === 'landing' ? (
        <LandingView
          onOpenApp={() => navigate('app')}
          onOpenDesktopInfo={() => setDesktopInfoOpen(true)}
        />
      ) : (
        <WorkspaceView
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
          pageSize={pageSize}
          onChangePageSize={setPageSize}
          pdfName={pdfName}
          onChangePdfName={setPdfName}
          selectedIds={selectedIds}
          onToggleSelectId={handleToggleSelectId}
          onSetSelectedIds={setSelectedIds}
          focusedModId={focusedModId}
          onFocusMod={setFocusedModId}
          onReturnLanding={() => navigate('landing')}
          onOpenDesktopInfo={() => setDesktopInfoOpen(true)}
          onOpenProxySettings={() => setProxyOpen(true)}
          onRunDemo={handleRunDemo}
          onPickFolder={handlePickFolder}
          onPickZip={handlePickZip}
          onDropFiles={handleDropFiles}
          onCancelScan={cancelScan}
          onExportPdf={handleExportPdf}
          onReResolve={() => void reResolve()}
          onModRowContextMenu={openModRowContextMenu}
        />
      )}

      {scanResult ? (
        <div className="print-only-sheet">
          <ReportDocument
            metadata={scanResult.metadata}
            mods={printableMods}
            tone="paper"
            pageSize={pageSize}
            isPrintTarget
          />
        </div>
      ) : null}

      {proxyOpen ? (
        <ProxyDialog
          proxyUrl={proxyUrl}
          onSave={setProxyUrl}
          onReResolve={() => void reResolve()}
          hasScan={Boolean(scanResult)}
          onClose={() => setProxyOpen(false)}
        />
      ) : null}

      {desktopInfoOpen ? (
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
