import { useCallback, useEffect, useRef, useState } from 'react';
import { resolveMods, toInitialResolvedMods } from './modResolver';
import {
  clearAllRecentWorlds,
  loadRecentWorlds,
  removeRecentWorldById,
  upsertRecentWorld,
  type RecentSourceKind,
  type RecentWorldRecord,
} from './recentWorlds';
import {
  discoverWorldsFromEntries,
  pickLauncherFolderAndDiscover,
  supportsDirectoryPicker,
  type DiscoveredWorld,
} from './saveDiscovery';
import { trimNativeMemory } from './desktopBridge';
import {
  pickAndScanNativeSave,
  pickAndScanNativeSims3,
  pickAndScanNativeZip,
  scanDemoWorld,
  scanFileList,
  scanSaveEntries,
  scanZipFile,
} from './scannerBridge';
import type { ResolvedMod, SaveFileEntry, ScanProgressEvent, ScanResult } from './types';

const PROXY_STORAGE_KEY = 'indexa_curseforge_proxy_url';

const IDLE_PROGRESS: ScanProgressEvent = {
  stage: 'idle',
  message: 'Ready to scan a Java 1.13+ save folder or .zip archive',
  filesDone: 0,
  filesTotal: 0,
  chunksScanned: 0,
  blockEntitiesScanned: 0,
  elapsedMs: 0,
};

export type ScanSource =
  | { kind: 'demo' }
  | { kind: 'native' }
  | { kind: 'native-zip' }
  | { kind: 'native-sims3' }
  | { kind: 'zip'; file: File }
  | { kind: 'files'; files: FileList | File[] }
  | { kind: 'entries'; entries: SaveFileEntry[]; folderName?: string }
  | { kind: 'recent'; record: RecentWorldRecord }
  | { kind: 'discovered'; world: DiscoveredWorld };

export function useSaveScanner() {
  const [status, setStatus] = useState<ScanProgressEvent['stage']>('idle');
  const [progress, setProgress] = useState<ScanProgressEvent>(IDLE_PROGRESS);
  const [scanResult, setScanResult] = useState<ScanResult | null>(null);
  const [resolvedMods, setResolvedMods] = useState<ResolvedMod[]>([]);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);
  const [recentWorlds, setRecentWorlds] = useState<RecentWorldRecord[]>(loadRecentWorlds);
  const [discoveredWorlds, setDiscoveredWorlds] = useState<DiscoveredWorld[]>([]);
  const [activeSourceKind, setActiveSourceKind] = useState<RecentSourceKind>('folder');
  const [proxyUrl, setProxyUrlState] = useState<string>(() => {
    if (typeof localStorage === 'undefined') return '';
    return localStorage.getItem(PROXY_STORAGE_KEY) ?? '';
  });

  const abortRef = useRef<AbortController | null>(null);

  useEffect(() => {
    const onIdleBlur = () => {
      if (document.hidden || !document.hasFocus()) {
        trimNativeMemory();
      }
    };
    window.addEventListener('blur', onIdleBlur);
    document.addEventListener('visibilitychange', onIdleBlur);
    return () => {
      window.removeEventListener('blur', onIdleBlur);
      document.removeEventListener('visibilitychange', onIdleBlur);
      abortRef.current?.abort();
    };
  }, []);

  const setProxyUrl = useCallback((url: string) => {
    const clean = url.trim();
    setProxyUrlState(clean);
    if (typeof localStorage !== 'undefined') {
      try {
        if (clean) {
          localStorage.setItem(PROXY_STORAGE_KEY, clean);
        } else {
          localStorage.removeItem(PROXY_STORAGE_KEY);
        }
      } catch {
        // ignore storage failures
      }
    }
  }, []);

  const removeRecentWorld = useCallback((id: string) => {
    setRecentWorlds((prev) => removeRecentWorldById(prev, id));
  }, []);

  const clearRecentWorlds = useCallback(() => {
    setRecentWorlds(clearAllRecentWorlds());
  }, []);

  const clearDiscoveredWorlds = useCallback(() => {
    setDiscoveredWorlds([]);
  }, []);

  const runScan = useCallback(
    async (source: ScanSource) => {
      abortRef.current?.abort();

      if (source.kind === 'recent') {
        const rec = source.record;
        const restored: ScanResult = {
          metadata: rec.metadata,
          mods: rec.mods,
        };
        setErrorMessage(null);
        setActiveSourceKind(rec.sourceKind);
        setScanResult(restored);
        setResolvedMods(rec.mods);
        setStatus('complete');
        setProgress({
          stage: 'complete',
          message: `Reopened recent world · ${rec.mods.length} mods`,
          filesDone: rec.metadata.totalMcaFiles,
          filesTotal: rec.metadata.totalMcaFiles,
          chunksScanned: rec.metadata.totalChunksScanned,
          blockEntitiesScanned: rec.metadata.totalBlockEntitiesScanned,
          elapsedMs: rec.metadata.elapsedMs,
        });
        setRecentWorlds((prev) => upsertRecentWorld(prev, restored, rec.mods, rec.sourceKind));
        return;
      }

      const controller = new AbortController();
      abortRef.current = controller;

      const sourceKind: RecentSourceKind =
        source.kind === 'demo' ? 'demo' : source.kind === 'zip' ? 'zip' : 'folder';
      setActiveSourceKind(sourceKind);

      setErrorMessage(null);
      setStatus('metadata');
      setProgress({
        ...IDLE_PROGRESS,
        stage: 'metadata',
        message: source.kind === 'native' ? 'Waiting for folder selection…' : 'Opening save archive…',
      });

      const bridgeOptions = {
        signal: controller.signal,
        onProgress: (ev: ScanProgressEvent) => {
          setProgress(ev);
          setStatus(ev.stage);
        },
        onPartialResult: (partial: ScanResult) => {
          setScanResult(partial);
          setResolvedMods(toInitialResolvedMods(partial.mods));
        },
      };

      try {
        let result: ScanResult;
        if (source.kind === 'demo') {
          result = await scanDemoWorld(bridgeOptions);
        } else if (source.kind === 'native') {
          const native = await pickAndScanNativeSave(bridgeOptions);
          if (native.cancelled || !native.result) {
            setStatus('idle');
            setProgress(IDLE_PROGRESS);
            return;
          }
          result = native.result;
        } else if (source.kind === 'native-zip') {
          const native = await pickAndScanNativeZip(bridgeOptions);
          if (native.cancelled || !native.result) {
            setStatus('idle');
            setProgress(IDLE_PROGRESS);
            return;
          }
          result = native.result;
        } else if (source.kind === 'native-sims3') {
          const native = await pickAndScanNativeSims3(bridgeOptions);
          if (native.cancelled || !native.result) {
            setStatus('idle');
            setProgress(IDLE_PROGRESS);
            return;
          }
          result = native.result;
        } else if (source.kind === 'zip') {
          result = await scanZipFile(source.file, bridgeOptions);
        } else if (source.kind === 'discovered') {
          const entries = await source.world.loadEntries();
          result = await scanSaveEntries(entries, {
            ...bridgeOptions,
            folderName: source.world.folderName,
          });
        } else if (source.kind === 'entries') {
          const discovery = await discoverWorldsFromEntries(source.entries);
          if (discovery.mode === 'multi') {
            setDiscoveredWorlds(discovery.worlds);
            setScanResult(null);
            setResolvedMods([]);
            setStatus('idle');
            setProgress({
              ...IDLE_PROGRESS,
              message: `Located ${discovery.worlds.length} saves — choose a world to scan`,
            });
            return;
          }
          result = await scanSaveEntries(source.entries, {
            ...bridgeOptions,
            folderName: source.folderName,
          });
        } else {
          const arr = Array.from(source.files);
          if (!(arr.length === 1 && /\.zip$/i.test(arr[0].name))) {
            const entries: SaveFileEntry[] = arr.map((f) => ({
              path: (f as File & { webkitRelativePath?: string }).webkitRelativePath || f.name,
              size: f.size,
              readBytes: async () => new Uint8Array(await f.arrayBuffer()),
            }));
            const discovery = await discoverWorldsFromEntries(entries);
            if (discovery.mode === 'multi') {
              setDiscoveredWorlds(discovery.worlds);
              setScanResult(null);
              setResolvedMods([]);
              setStatus('idle');
              setProgress({
                ...IDLE_PROGRESS,
                message: `Located ${discovery.worlds.length} saves — choose a world to scan`,
              });
              return;
            }
          }
          result = await scanFileList(source.files, bridgeOptions);
        }

        const initialResolved = toInitialResolvedMods(result.mods);
        setScanResult(result);
        setResolvedMods(initialResolved);
        setRecentWorlds((prev) => upsertRecentWorld(prev, result, initialResolved, sourceKind));

        if (controller.signal.aborted) {
          setStatus('cancelled');
          return;
        }

        if (result.metadata.loader === 'sims3') {
          setStatus('complete');
          setProgress((prev) => ({
            ...prev,
            stage: 'complete',
            message: `Scanned ${result.metadata.totalChunksScanned} DBPF entries · ${initialResolved.length} mods/traces indexed`,
          }));
          return;
        }

        setStatus('resolving');
        setProgress((prev) => ({
          ...prev,
          stage: 'resolving',
          message: `Resolving ${result.mods.length} mods on Modrinth${proxyUrl ? ' & CurseForge' : ''}…`,
        }));

        const resolved = await resolveMods(result.mods, result.metadata, {
          curseforgeProxyUrl: proxyUrl,
          signal: controller.signal,
          onProgress: (done, total, currentModId) => {
            setProgress((prev) => ({
              ...prev,
              stage: 'resolving',
              message: `Resolving ${currentModId} (${done}/${total})`,
              filesDone: done,
              filesTotal: total,
            }));
          },
          onUpdate: (updated) => {
            setResolvedMods(updated);
          },
        });

        setResolvedMods(resolved);
        setRecentWorlds((prev) => upsertRecentWorld(prev, result, resolved, sourceKind));
        setStatus(controller.signal.aborted ? 'cancelled' : 'complete');
        setProgress((prev) => ({
          ...prev,
          stage: controller.signal.aborted ? 'cancelled' : 'complete',
          message: controller.signal.aborted
            ? 'Resolution cancelled'
            : `Scanned ${result.metadata.totalChunksScanned} chunks · ${resolved.length} mods indexed`,
        }));
      } catch (err) {
        const msg = err instanceof Error ? err.message : 'Unable to scan save files.';
        setScanResult(null);
        setResolvedMods([]);
        setErrorMessage(msg);
        setStatus('error');
        setProgress((prev) => ({ ...prev, stage: 'error', message: msg }));
      }
    },
    [proxyUrl]
  );

  const locateSavesFolder = useCallback(async (): Promise<{ useFallback: boolean }> => {
    if (!supportsDirectoryPicker()) {
      return { useFallback: true };
    }
    const res = await pickLauncherFolderAndDiscover();
    if (res.cancelled) {
      return { useFallback: false };
    }
    if (res.singleEntries) {
      await runScan({
        kind: 'entries',
        entries: res.singleEntries,
        folderName: res.singleFolderName,
      });
      return { useFallback: false };
    }
    setDiscoveredWorlds(res.worlds);
    if (res.worlds.length > 0) {
      setErrorMessage(null);
      setStatus('idle');
      setProgress({
        ...IDLE_PROGRESS,
        message: `Located ${res.worlds.length} saves — choose a world to scan`,
      });
    } else {
      setErrorMessage('No worlds containing level.dat were found inside that folder.');
      setStatus('error');
    }
    return { useFallback: false };
  }, [runScan]);

  const reResolve = useCallback(async () => {
    if (!scanResult) return;
    abortRef.current?.abort();
    const controller = new AbortController();
    abortRef.current = controller;

    setStatus('resolving');
    setProgress((prev) => ({
      ...prev,
      stage: 'resolving',
      message: `Re-resolving ${scanResult.mods.length} mods…`,
    }));

    const resolved = await resolveMods(scanResult.mods, scanResult.metadata, {
      curseforgeProxyUrl: proxyUrl,
      signal: controller.signal,
      onProgress: (done, total, currentModId) => {
        setProgress((prev) => ({
          ...prev,
          stage: 'resolving',
          message: `Resolving ${currentModId} (${done}/${total})`,
          filesDone: done,
          filesTotal: total,
        }));
      },
      onUpdate: (updated) => {
        setResolvedMods(updated);
      },
    });
    setResolvedMods(resolved);
    setRecentWorlds((prev) => upsertRecentWorld(prev, scanResult, resolved, activeSourceKind));
    setStatus(controller.signal.aborted ? 'cancelled' : 'complete');
  }, [scanResult, proxyUrl, activeSourceKind]);

  const cancelScan = useCallback(() => {
    abortRef.current?.abort();
    setStatus('cancelled');
    setProgress((prev) => ({
      ...prev,
      stage: 'cancelled',
      message: 'Scan cancelled — Stage 1 metadata preserved',
    }));
  }, []);

  const reset = useCallback(() => {
    abortRef.current?.abort();
    setScanResult(null);
    setResolvedMods([]);
    setErrorMessage(null);
    setStatus('idle');
    setProgress(IDLE_PROGRESS);
  }, []);

  return {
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
    startScan: runScan,
    reResolve,
    cancelScan,
    reset,
  };
}
