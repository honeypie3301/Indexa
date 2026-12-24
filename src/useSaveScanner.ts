import { useCallback, useEffect, useRef, useState } from 'react';
import { resolveMods, toInitialResolvedMods } from './modResolver';
import { pickAndScanNativeSave, scanDemoWorld, scanFileList, scanZipFile } from './scannerBridge';
import type { ResolvedMod, ScanProgressEvent, ScanResult } from './types';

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

export function useSaveScanner() {
  const [status, setStatus] = useState<ScanProgressEvent['stage']>('idle');
  const [progress, setProgress] = useState<ScanProgressEvent>(IDLE_PROGRESS);
  const [scanResult, setScanResult] = useState<ScanResult | null>(null);
  const [resolvedMods, setResolvedMods] = useState<ResolvedMod[]>([]);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);
  const [proxyUrl, setProxyUrlState] = useState<string>(() => {
    if (typeof localStorage === 'undefined') return '';
    return localStorage.getItem(PROXY_STORAGE_KEY) ?? '';
  });

  const abortRef = useRef<AbortController | null>(null);

  useEffect(() => {
    return () => {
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

  const runScan = useCallback(
    async (
      source:
        | { kind: 'demo' }
        | { kind: 'native' }
        | { kind: 'zip'; file: File }
        | { kind: 'files'; files: FileList | File[] }
    ) => {
      abortRef.current?.abort();
      const controller = new AbortController();
      abortRef.current = controller;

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
        } else if (source.kind === 'zip') {
          result = await scanZipFile(source.file, bridgeOptions);
        } else {
          result = await scanFileList(source.files, bridgeOptions);
        }

        setScanResult(result);
        setResolvedMods(toInitialResolvedMods(result.mods));

        if (controller.signal.aborted) {
          setStatus('cancelled');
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
        setErrorMessage(msg);
        setStatus('error');
        setProgress((prev) => ({ ...prev, stage: 'error', message: msg }));
      }
    },
    [proxyUrl]
  );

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
    setStatus(controller.signal.aborted ? 'cancelled' : 'complete');
  }, [scanResult, proxyUrl]);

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
    proxyUrl,
    setProxyUrl,
    startScan: runScan,
    reResolve,
    cancelScan,
    reset,
  };
}
