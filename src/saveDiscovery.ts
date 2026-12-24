import { asCompound, asString, parseNbtBytes } from './scanner/nbt';
import type { SaveFileEntry } from './types';

export interface DiscoveredWorld {
  id: string;
  levelName: string;
  folderName: string;
  mcVersion: string;
  launcherLabel: string;
  loadEntries: () => Promise<SaveFileEntry[]>;
}

interface DirectoryHandleLike {
  kind: 'directory' | 'file';
  name: string;
  values: () => AsyncIterable<DirectoryHandleLike | FileHandleLike>;
  getFileHandle?: (name: string) => Promise<FileHandleLike>;
}

interface FileHandleLike {
  kind: 'file';
  name: string;
  getFile: () => Promise<File>;
}

const SKIP_WALK_DIRS = new Set([
  'region',
  'entities',
  'poi',
  'dim-1',
  'dim1',
  'dimensions',
  'data',
  'playerdata',
  'stats',
  'advancements',
  'datapacks',
  'serverconfig',
  'mods',
  'libraries',
  'assets',
  'logs',
  'resourcepacks',
  'shaderpacks',
  'screenshots',
  'crash-reports',
  'config',
  'backups',
  '.git',
  'node_modules',
]);

export function inferLauncherLabel(pathParts: string[]): string {
  const clean = pathParts.map((p) => p.trim()).filter(Boolean);
  const low = clean.map((p) => p.toLowerCase());

  for (let i = 0; i < low.length; i += 1) {
    const seg = low[i];
    if ((seg === 'modrinthapp' || seg === 'com.modrinth.theseus') && low[i + 1] === 'profiles' && clean[i + 2]) {
      return `Modrinth (${clean[i + 2]})`;
    }
    if (seg === 'curseforge' && low[i + 1] === 'minecraft' && low[i + 2] === 'instances' && clean[i + 3]) {
      return `CurseForge (${clean[i + 3]})`;
    }
    if (
      (seg === 'prismlauncher' ||
        seg === 'pollymc' ||
        seg === 'multimc' ||
        seg === 'ultimmc' ||
        seg === 'fjordlauncher') &&
      low[i + 1] === 'instances' &&
      clean[i + 2]
    ) {
      const brand =
        seg === 'prismlauncher'
          ? 'Prism'
          : seg === 'pollymc'
            ? 'PollyMC'
            : seg === 'ultimmc'
              ? 'UltimMC'
              : seg === 'fjordlauncher'
                ? 'Fjord'
                : 'MultiMC';
      return `${brand} (${clean[i + 2]})`;
    }
    if (seg === 'atlauncher' && low[i + 1] === 'instances' && clean[i + 2]) {
      return `ATLauncher (${clean[i + 2]})`;
    }
    if ((seg === 'gdlauncher_next' || seg === 'gdlauncher_carbon') && low[i + 1] === 'instances' && clean[i + 2]) {
      return `GDLauncher (${clean[i + 2]})`;
    }
    if (seg === '.tlauncher') {
      return 'Legacy Launcher';
    }
    if (seg === 'versions' && clean[i + 1] && low[i + 2] === 'saves') {
      return `Versioned (${clean[i + 1]})`;
    }
    if (seg === 'instances' && clean[i + 1] && low[i + 2] === 'saves') {
      return `Instance (${clean[i + 1]})`;
    }
    if (seg === 'profiles' && clean[i + 1] && low[i + 2] === 'saves') {
      return `Profile (${clean[i + 1]})`;
    }
  }

  const savesIdx = low.lastIndexOf('saves');
  if (savesIdx > 0) {
    const parent = clean[savesIdx - 1];
    const parentLow = low[savesIdx - 1];
    if (parentLow === '.minecraft' || parentLow === 'minecraft') {
      if (savesIdx >= 2 && low[savesIdx - 2] !== 'instances' && low[savesIdx - 2] !== 'saves') {
        return clean[savesIdx - 2];
      }
      return '.minecraft';
    }
    return parent;
  }

  return 'Folder';
}

export function peekLevelDatSummary(
  bytes: Uint8Array,
  fallbackFolder: string
): { levelName: string; mcVersion: string } {
  try {
    const root = parseNbtBytes(bytes, { skipNumericArrays: true });
    const data = asCompound(root.Data);
    const levelName = asString(data?.LevelName)?.trim() || fallbackFolder;
    const versionComp = asCompound(data?.Version);
    const mcVersion = asString(versionComp?.Name)?.trim() || 'Unknown';
    return { levelName, mcVersion };
  } catch {
    return { levelName: fallbackFolder, mcVersion: 'Unknown' };
  }
}

export async function discoverWorldsFromEntries(
  entries: SaveFileEntry[]
): Promise<{ mode: 'single' } | { mode: 'multi'; worlds: DiscoveredWorld[] }> {
  const levelDatEntries = entries.filter((e) => {
    const norm = e.path.replace(/\\/g, '/').replace(/^\/+/, '');
    const low = norm.toLowerCase();
    return low === 'level.dat' || low.endsWith('/level.dat');
  });

  if (levelDatEntries.length <= 1) {
    return { mode: 'single' };
  }

  const worlds: DiscoveredWorld[] = [];
  const seenPrefixes = new Set<string>();

  for (const ldat of levelDatEntries) {
    const norm = ldat.path.replace(/\\/g, '/').replace(/^\/+/, '');
    const slashIdx = norm.lastIndexOf('/');
    const prefix = slashIdx >= 0 ? norm.slice(0, slashIdx) : '';
    const prefixKey = prefix.toLowerCase();
    if (seenPrefixes.has(prefixKey)) continue;
    seenPrefixes.add(prefixKey);

    const parts = prefix ? prefix.split('/').filter(Boolean) : [];
    const folderName = parts[parts.length - 1] || 'world';
    const launcherLabel = inferLauncherLabel(parts.slice(0, -1));

    let summary = { levelName: folderName, mcVersion: 'Unknown' };
    try {
      const bytes = await ldat.readBytes();
      summary = peekLevelDatSummary(bytes, folderName);
    } catch {
      // Keep fallback summary
    }

    const worldPrefix = prefix ? `${prefix}/` : '';
    const slice = entries
      .filter((e) => {
        const ep = e.path.replace(/\\/g, '/').replace(/^\/+/, '');
        return worldPrefix ? ep.startsWith(worldPrefix) : true;
      })
      .map((e) => ({
        ...e,
        path: worldPrefix
          ? `${folderName}/${e.path.replace(/\\/g, '/').replace(/^\/+/, '').slice(worldPrefix.length)}`
          : e.path,
      }));

    worlds.push({
      id: `${prefix || folderName}|${summary.levelName}`,
      levelName: summary.levelName,
      folderName,
      mcVersion: summary.mcVersion,
      launcherLabel,
      loadEntries: async () => slice,
    });
  }

  if (worlds.length <= 1) {
    return { mode: 'single' };
  }

  worlds.sort((a, b) => a.levelName.localeCompare(b.levelName));
  return { mode: 'multi', worlds };
}

async function collectDirHandleFiles(
  dir: DirectoryHandleLike,
  prefix: string,
  out: SaveFileEntry[]
): Promise<void> {
  for await (const handle of dir.values()) {
    const rel = prefix ? `${prefix}/${handle.name}` : handle.name;
    if (handle.kind === 'file') {
      const fh = handle as FileHandleLike;
      const file = await fh.getFile();
      out.push({
        path: rel,
        size: file.size,
        readBytes: async () => new Uint8Array(await file.arrayBuffer()),
      });
    } else if (handle.kind === 'directory') {
      await collectDirHandleFiles(handle as DirectoryHandleLike, rel, out);
    }
  }
}

export function supportsDirectoryPicker(): boolean {
  return typeof window !== 'undefined' && typeof (window as unknown as { showDirectoryPicker?: unknown }).showDirectoryPicker === 'function';
}

export async function pickLauncherFolderAndDiscover(): Promise<
  | { cancelled: true }
  | { cancelled: false; worlds: DiscoveredWorld[]; singleEntries?: SaveFileEntry[]; singleFolderName?: string }
> {
  const picker = (window as unknown as {
    showDirectoryPicker?: (opts?: { mode?: 'read' | 'readwrite' }) => Promise<DirectoryHandleLike>;
  }).showDirectoryPicker;
  if (!picker) {
    return { cancelled: true };
  }

  let root: DirectoryHandleLike;
  try {
    root = await picker({ mode: 'read' });
  } catch {
    return { cancelled: true };
  }

  const found: Array<{ handle: DirectoryHandleLike; parts: string[]; levelFile: FileHandleLike }> = [];

  const walk = async (dir: DirectoryHandleLike, parts: string[], depth: number): Promise<void> => {
    let levelFile: FileHandleLike | null = null;
    const subdirs: DirectoryHandleLike[] = [];
    try {
      for await (const child of dir.values()) {
        if (child.kind === 'file' && child.name.toLowerCase() === 'level.dat') {
          levelFile = child as FileHandleLike;
        } else if (child.kind === 'directory') {
          const lowName = child.name.toLowerCase();
          if (!SKIP_WALK_DIRS.has(lowName)) {
            subdirs.push(child as DirectoryHandleLike);
          }
        }
      }
    } catch {
      return;
    }

    if (levelFile) {
      found.push({ handle: dir, parts, levelFile });
      return;
    }
    if (depth >= 5) return;

    for (const sub of subdirs) {
      await walk(sub, [...parts, sub.name], depth + 1);
      if (found.length >= 60) break;
    }
  };

  await walk(root, [root.name], 0);

  if (found.length === 1) {
    const only = found[0];
    const entries: SaveFileEntry[] = [];
    await collectDirHandleFiles(only.handle, only.handle.name, entries);
    return { cancelled: false, worlds: [], singleEntries: entries, singleFolderName: only.handle.name };
  }

  const worlds: DiscoveredWorld[] = [];
  for (const item of found) {
    const folderName = item.parts[item.parts.length - 1] || item.handle.name;
    const launcherLabel = inferLauncherLabel(item.parts.slice(0, -1));
    let summary = { levelName: folderName, mcVersion: 'Unknown' };
    try {
      const f = await item.levelFile.getFile();
      const bytes = new Uint8Array(await f.arrayBuffer());
      summary = peekLevelDatSummary(bytes, folderName);
    } catch {
      // Keep fallback
    }
    worlds.push({
      id: `${item.parts.join('/')}|${summary.levelName}`,
      levelName: summary.levelName,
      folderName,
      mcVersion: summary.mcVersion,
      launcherLabel,
      loadEntries: async () => {
        const out: SaveFileEntry[] = [];
        await collectDirHandleFiles(item.handle, folderName, out);
        return out;
      },
    });
  }

  worlds.sort((a, b) => a.levelName.localeCompare(b.levelName));
  return { cancelled: false, worlds };
}
