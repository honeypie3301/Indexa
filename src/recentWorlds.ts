import type { ResolvedMod, ScanMetadata, ScanResult } from './types';

export type RecentSourceKind = 'folder' | 'zip' | 'demo';

export interface RecentWorldRecord {
  id: string;
  levelName: string;
  folderName?: string;
  mcVersion: string;
  loader: string;
  modCount: number;
  sourceKind: RecentSourceKind;
  savedAt: number;
  metadata: ScanMetadata;
  mods: ResolvedMod[];
}

const RECENT_STORAGE_KEY = 'indexa_recent_worlds_v1';
const MAX_RECENT_WORLDS = 5;

export function makeRecentWorldId(
  metadata: Pick<ScanMetadata, 'levelName' | 'folderName' | 'mcVersion' | 'loader'>,
  sourceKind: RecentSourceKind
): string {
  const folder = (metadata.folderName ?? '').trim().toLowerCase();
  const level = metadata.levelName.trim().toLowerCase();
  return `${sourceKind}|${folder || level}|${metadata.mcVersion}|${metadata.loader}`;
}

export function loadRecentWorlds(): RecentWorldRecord[] {
  try {
    if (typeof localStorage === 'undefined') return [];
    const raw = localStorage.getItem(RECENT_STORAGE_KEY);
    if (!raw) return [];
    const parsed = JSON.parse(raw) as unknown;
    if (!Array.isArray(parsed)) return [];
    return parsed
      .filter(
        (item): item is RecentWorldRecord =>
          Boolean(item) &&
          typeof item === 'object' &&
          typeof (item as RecentWorldRecord).id === 'string' &&
          typeof (item as RecentWorldRecord).levelName === 'string' &&
          (item as RecentWorldRecord).sourceKind !== 'demo' &&
          Boolean((item as RecentWorldRecord).metadata) &&
          Array.isArray((item as RecentWorldRecord).mods)
      )
      .slice(0, MAX_RECENT_WORLDS);
  } catch {
    return [];
  }
}

export function saveRecentWorldsList(list: RecentWorldRecord[]): RecentWorldRecord[] {
  const trimmed = list.slice(0, MAX_RECENT_WORLDS);
  try {
    if (typeof localStorage === 'undefined') return trimmed;
    if (trimmed.length === 0) {
      localStorage.removeItem(RECENT_STORAGE_KEY);
      return [];
    }
    let candidate = trimmed;
    while (candidate.length > 0) {
      try {
        localStorage.setItem(RECENT_STORAGE_KEY, JSON.stringify(candidate));
        return candidate;
      } catch {
        candidate = candidate.slice(0, candidate.length - 1);
      }
    }
  } catch {
    // Ignore storage failures
  }
  return trimmed;
}

export function upsertRecentWorld(
  current: RecentWorldRecord[],
  scanResult: ScanResult,
  resolvedMods: ResolvedMod[],
  sourceKind: RecentSourceKind
): RecentWorldRecord[] {
  if (sourceKind === 'demo') {
    return current.filter((item) => item.sourceKind !== 'demo');
  }
  const id = makeRecentWorldId(scanResult.metadata, sourceKind);
  const entry: RecentWorldRecord = {
    id,
    levelName: scanResult.metadata.levelName,
    folderName: scanResult.metadata.folderName,
    mcVersion: scanResult.metadata.mcVersion,
    loader: scanResult.metadata.loader,
    modCount: resolvedMods.length,
    sourceKind,
    savedAt: Date.now(),
    metadata: scanResult.metadata,
    mods: resolvedMods,
  };
  const next = [entry, ...current.filter((item) => item.id !== id)].slice(0, MAX_RECENT_WORLDS);
  return saveRecentWorldsList(next);
}

export function removeRecentWorldById(
  current: RecentWorldRecord[],
  id: string
): RecentWorldRecord[] {
  return saveRecentWorldsList(current.filter((item) => item.id !== id));
}

export function clearAllRecentWorlds(): RecentWorldRecord[] {
  return saveRecentWorldsList([]);
}
