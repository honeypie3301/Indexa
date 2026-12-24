import type { SaveFileEntry } from './types';

interface DesktopWindow extends Window {
  __INDEXA_DESKTOP__?: boolean;
  __INDEXA_TOKEN__?: string;
}

interface NativePickSaveResponse {
  cancelled?: boolean;
  rootDir?: string;
  files?: Array<{ path: string; size: number }>;
}

export function isDesktopApp(): boolean {
  if (typeof window !== 'undefined' && (window as DesktopWindow).__INDEXA_DESKTOP__ === true) {
    return true;
  }
  return import.meta.env.VITE_INDEXA_DESKTOP === '1';
}

export function getDesktopToken(): string {
  if (typeof window === 'undefined') return '';
  return (window as DesktopWindow).__INDEXA_TOKEN__ ?? '';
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
