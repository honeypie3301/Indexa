import type { SaveFileEntry, ScanProgressEvent, ScanResult } from './types';

interface TauriInternals {
  invoke: <T = unknown>(cmd: string, args?: Record<string, unknown>) => Promise<T>;
  transformCallback?: (callback: (payload: unknown) => void, once?: boolean) => number;
}

interface DesktopWindow extends Window {
  __INDEXA_DESKTOP__?: boolean;
  __INDEXA_TOKEN__?: string;
  __TAURI_INTERNALS__?: TauriInternals;
}

interface NativePickSaveResponse {
  cancelled?: boolean;
  rootDir?: string;
  files?: Array<{ path: string; size: number }>;
}

export function isTauriApp(): boolean {
  return typeof window !== 'undefined' && Boolean((window as DesktopWindow).__TAURI_INTERNALS__);
}

export function isDesktopApp(): boolean {
  if (isTauriApp()) {
    return true;
  }
  if (typeof window !== 'undefined' && (window as DesktopWindow).__INDEXA_DESKTOP__ === true) {
    return true;
  }
  return import.meta.env.VITE_INDEXA_DESKTOP === '1';
}

export function getDesktopToken(): string {
  if (typeof window === 'undefined') return '';
  return (window as DesktopWindow).__INDEXA_TOKEN__ ?? '';
}

export async function tauriInvoke<T>(cmd: string, args?: Record<string, unknown>): Promise<T> {
  const internals = (window as DesktopWindow).__TAURI_INTERNALS__;
  if (!internals) {
    throw new Error('Tauri runtime is not available.');
  }
  return internals.invoke<T>(cmd, args);
}

export async function tauriListen<T>(
  event: string,
  handler: (payload: T) => void
): Promise<() => void> {
  const internals = (window as DesktopWindow).__TAURI_INTERNALS__;
  if (!internals || typeof internals.transformCallback !== 'function') {
    return () => {};
  }
  const callbackId = internals.transformCallback((ev: unknown) => {
    const wrapped = ev as { payload?: T };
    if (wrapped && 'payload' in wrapped && wrapped.payload !== undefined) {
      handler(wrapped.payload);
    } else {
      handler(ev as T);
    }
  });
  try {
    const eventId = await internals.invoke<number>('plugin:event|listen', {
      event,
      target: { kind: 'Any' },
      handler: callbackId,
    });
    return () => {
      void internals.invoke('plugin:event|unlisten', { event, eventId }).catch(() => {});
    };
  } catch {
    return () => {};
  }
}

export function trimNativeMemory(): void {
  if (!isTauriApp()) return;
  void tauriInvoke('trim_memory').catch(() => {});
}

export async function tauriCurseForgeSearch<T>(params: {
  apiKey: string;
  query: string;
  mcVersion?: string;
  modLoaderType?: number | null;
}): Promise<T> {
  return tauriInvoke<T>('curseforge_search', {
    apiKey: params.apiKey,
    query: params.query,
    mcVersion: params.mcVersion ?? null,
    modLoaderType: params.modLoaderType ?? null,
  });
}

export function openExternalUrl(url: string): void {
  if (isTauriApp()) {
    void tauriInvoke('open_external_url', { url }).catch(() => {
      window.open(url, '_blank', 'noopener,noreferrer');
    });
    return;
  }
  window.open(url, '_blank', 'noopener,noreferrer');
}

export async function tauriPickAndScan(
  mode: 'folder' | 'zip' | 'sims3-folder',
  onProgress?: (event: ScanProgressEvent) => void
): Promise<{ cancelled: boolean; result?: ScanResult }> {
  const unlisten = onProgress
    ? await tauriListen<ScanProgressEvent>('scan-progress', onProgress)
    : () => {};
  try {
    const cmd =
      mode === 'zip'
        ? 'pick_and_scan_zip'
        : mode === 'sims3-folder'
          ? 'pick_and_scan_sims3_save'
          : 'pick_and_scan_save';
    const res = await tauriInvoke<ScanResult | null>(cmd);
    if (!res) {
      return { cancelled: true };
    }
    return { cancelled: false, result: res };
  } finally {
    unlisten();
  }
}

export async function pickNativeSaveFolder(): Promise<{
  cancelled: boolean;
  rootDir: string;
  entries: SaveFileEntry[];
}> {
  const token = getDesktopToken();
  const headers: HeadersInit = token ? { 'X-Indexa-Token': token } : {};
  const query = token ? `?t=${encodeURIComponent(token)}` : '';
  const response = await fetch(`./api/pick-save${query}`, {
    method: 'POST',
    headers,
    cache: 'no-store',
  });
  if (!response.ok) {
    throw new Error(`Desktop bridge returned ${response.status}`);
  }
  const data = (await response.json()) as NativePickSaveResponse;
  if (data.cancelled || !data.rootDir) {
    return { cancelled: true, rootDir: '', entries: [] };
  }
  const entries: SaveFileEntry[] = (data.files ?? []).map((file) => ({
    path: file.path,
    size: file.size,
    readBytes: async () => {
      const params = new URLSearchParams();
      if (token) params.set('t', token);
      params.set('root', data.rootDir ?? '');
      params.set('path', file.path);
      const fileRes = await fetch(`./api/read-file?${params.toString()}`, {
        headers,
        cache: 'no-store',
      });
      if (!fileRes.ok) {
        throw new Error(`Failed reading ${file.path} (${fileRes.status})`);
      }
      return new Uint8Array(await fileRes.arrayBuffer());
    },
  }));
  return { cancelled: false, rootDir: data.rootDir, entries };
}
