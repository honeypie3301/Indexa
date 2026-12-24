import { unzipSync } from 'fflate';
import {
  KNOWN_SIBLING_FOLDERS,
  SKIPPED_CACHE_PATTERN,
  parseValidResourceLocation,
  resolveCanonicalAlias,
  shouldCollapseBundledSubmodule,
} from './filters';
import { scanMcaBytes, type McaFileGroup } from './mca';
import { asCompound, asList, asNumber, asString, parseNbtBytes, walkNbtStrings } from './nbt';
import type {
  DetectedMod,
  EvidenceRecord,
  EvidenceSource,
  ModBucket,
  SaveFileEntry,
  ScanMetadata,
  ScanProgressEvent,
  ScanResult,
} from '../types';

const SAMPLE_CAP = 8;

interface ModAccumulator {
  id: string;
  detectedVersion?: string;
  inLoadingModList: boolean;
  hasLiveEvidence: boolean;
  totalHits: number;
  evidenceByKey: Map<string, EvidenceRecord>;
}

class EvidenceCollector {
  readonly activeModIds = new Set<string>();
  readonly mods = new Map<string, ModAccumulator>();

  registerActiveMod(id: string, version?: string): void {
    const clean = id.trim().toLowerCase();
    if (!clean || clean === 'minecraft' || clean === 'neoforge' || clean === 'forge' || clean === 'fabricloader') {
      return;
    }
    this.activeModIds.add(clean);
    const acc = this.getOrCreate(clean);
    acc.inLoadingModList = true;
    acc.hasLiveEvidence = true;
    if (version && !acc.detectedVersion) {
      acc.detectedVersion = version;
    }
    this.addEvidence(clean, 'level_dat_modlist', 'level.dat (fml.LoadingModList)', version ? `${clean}@${version}` : clean, 1);
  }

  private getOrCreate(id: string): ModAccumulator {
    let acc = this.mods.get(id);
    if (!acc) {
      acc = {
        id,
        inLoadingModList: false,
        hasLiveEvidence: false,
        totalHits: 0,
        evidenceByKey: new Map(),
      };
      this.mods.set(id, acc);
    }
    return acc;
  }

  addEvidence(
    rawModId: string,
    source: EvidenceSource,
    location: string,
    sample: string,
    count = 1
  ): void {
    const canonical = resolveCanonicalAlias(rawModId, this.activeModIds);
    const acc = this.getOrCreate(canonical);
    acc.totalHits += count;

    if (
      source === 'level_dat_modlist' ||
      source === 'level_dat_datapacks' ||
      source === 'playerdata' ||
      source === 'region_block_palette' ||
      source === 'entity_data'
    ) {
      acc.hasLiveEvidence = true;
    }

    const key = `${source}|${location}`;
    let rec = acc.evidenceByKey.get(key);
    if (!rec) {
      rec = { source, location, hitCount: 0, samples: [] };
      acc.evidenceByKey.set(key, rec);
    }
    rec.hitCount += count;
    if (sample && rec.samples.length < SAMPLE_CAP && !rec.samples.includes(sample)) {
      rec.samples.push(sample);
    }
  }

  addResourceString(rawText: string, source: EvidenceSource, location: string): void {
    const parsed = parseValidResourceLocation(rawText);
    if (!parsed) return;
    this.addEvidence(parsed.namespace, source, location, parsed.full, 1);
  }

  snapshot(hasAuthoritativeModList: boolean): DetectedMod[] {
    const result: DetectedMod[] = [];
    for (const acc of this.mods.values()) {
      if (shouldCollapseBundledSubmodule(acc.id, this.activeModIds)) {
        continue;
      }
      let bucket: ModBucket;
      if (hasAuthoritativeModList) {
        bucket = acc.inLoadingModList ? 'active' : 'historical_removed';
      } else {
        bucket = acc.hasLiveEvidence || acc.totalHits >= 2 ? 'active' : 'historical_removed';
      }

      const evidence = Array.from(acc.evidenceByKey.values()).sort((a, b) => b.hitCount - a.hitCount);
      result.push({
        id: acc.id,
        detectedVersion: acc.detectedVersion,
        bucket,
        totalHits: acc.totalHits,
        evidence,
      });
    }

    result.sort((a, b) => {
      const order: Record<ModBucket, number> = {
        active: 0,
        required_dependency: 1,
        historical_removed: 2,
        unresolved: 3,
      };
      if (order[a.bucket] !== order[b.bucket]) {
        return order[a.bucket] - order[b.bucket];
      }
      return b.totalHits - a.totalHits || a.id.localeCompare(b.id);
    });

    return result;
  }
}

export function normalizeSaveEntries(entries: SaveFileEntry[]): {
  entries: SaveFileEntry[];
  rootPrefix: string;
} {
  const cleaned = entries.map((e) => ({
    ...e,
    path: e.path.replace(/\\/g, '/').replace(/^\/+/, ''),
  }));

  const levelDat = cleaned.find((e) => /(^|\/)level\.dat$/i.test(e.path));
  const rootPrefix = levelDat ? levelDat.path.slice(0, levelDat.path.length - 'level.dat'.length) : '';

  const relative = cleaned
    .filter((e) => (rootPrefix ? e.path.startsWith(rootPrefix) : true))
    .map((e) => ({
      ...e,
      path: rootPrefix ? e.path.slice(rootPrefix.length) : e.path,
    }));

  return { entries: relative, rootPrefix };
}

export function entriesFromZipBytes(zipBytes: Uint8Array): SaveFileEntry[] {
  const archive = unzipSync(zipBytes);
  return Object.entries(archive)
    .filter(([name]) => !name.endsWith('/'))
    .map(([name, data]) => ({
      path: name,
      size: data.byteLength,
      readBytes: async () => data,
    }));
}

function detectLoader(brands: string[], hasFml: boolean): ScanMetadata['loader'] {
  const joined = brands.join(' ').toLowerCase();
  if (joined.includes('neoforge')) return 'neoforge';
  if (joined.includes('forge') || hasFml) return 'forge';
  if (joined.includes('quilt')) return 'quilt';
  if (joined.includes('fabric')) return 'fabric';
  if (joined.includes('vanilla')) return 'vanilla';
  return 'unknown';
}

function collectJsonStrings(value: unknown, onStr: (s: string) => void, depth = 0): void {
  if (depth > 32 || value === null || value === undefined) return;
  if (typeof value === 'string') {
    onStr(value);
    return;
  }
  if (Array.isArray(value)) {
    for (const item of value) {
      collectJsonStrings(item, onStr, depth + 1);
    }
    return;
  }
  if (typeof value === 'object') {
    for (const [k, v] of Object.entries(value as Record<string, unknown>)) {
      onStr(k);
      collectJsonStrings(v, onStr, depth + 1);
    }
  }
}

export interface RunScanCallbacks {
  folderName?: string;
  onProgress?: (event: ScanProgressEvent) => void;
  onPartialResult?: (result: ScanResult) => void;
  signal?: AbortSignal;
}

export async function runTwoStageSaveScan(
  rawEntries: SaveFileEntry[],
  callbacks: RunScanCallbacks = {}
): Promise<ScanResult> {
  const startTime = Date.now();
  const elapsed = () => Math.max(0, Date.now() - startTime);
  const { entries, rootPrefix } = normalizeSaveEntries(rawEntries);
  const prefixFolder = rootPrefix.split('/').filter(Boolean).pop();
  const saveFolderName = prefixFolder || callbacks.folderName?.trim() || undefined;
  const collector = new EvidenceCollector();
  const decoder = new TextDecoder('utf-8', { fatal: false });

  const dimensions = new Set<string>(['minecraft:overworld']);
  const skippedBinaryCaches: string[] = [];
  const siblingFolders = new Set<string>();

  let levelName = saveFolderName ?? 'Unknown World';
  let mcVersion = 'Unknown';
  let dataVersion = 0;
  let loader: ScanMetadata['loader'] = 'unknown';
  let hasAuthoritativeModList = false;

  const emitProgress = (
    stage: ScanProgressEvent['stage'],
    message: string,
    filesDone: number,
    filesTotal: number,
    chunksScanned: number,
    blockEntitiesScanned: number,
    currentDimension?: string
  ) => {
    callbacks.onProgress?.({
      stage,
      message,
      filesDone,
      filesTotal,
      chunksScanned,
      blockEntitiesScanned,
      currentDimension,
      elapsedMs: elapsed(),
    });
  };

  emitProgress('metadata', 'Reading level.dat and world metadata…', 0, entries.length, 0, 0);

  const levelDatEntry = entries.find((e) => e.path === 'level.dat');
  if (levelDatEntry) {
    try {
      const nbt = parseNbtBytes(await levelDatEntry.readBytes(), { skipNumericArrays: true });
      const data = asCompound(nbt.Data) ?? nbt;

      levelName = asString(data.LevelName) ?? levelName;
      const versionObj = asCompound(data.Version);
      mcVersion = asString(versionObj?.Name) ?? mcVersion;
      dataVersion = asNumber(data.DataVersion) ?? dataVersion;

      const brandsRaw = asList(data.ServerBrands) ?? [];
      const brands = brandsRaw.map((b) => asString(b)).filter((b): b is string => Boolean(b));

      const fml =
        asCompound(nbt.fml) ??
        asCompound(data.fml) ??
        asCompound(nbt.FML) ??
        asCompound(data.FML);
      const loadingList = asList(fml?.LoadingModList) ?? asList(fml?.ModList) ?? [];
      if (loadingList.length > 0) {
        hasAuthoritativeModList = true;
        for (const itemRaw of loadingList) {
          const item = asCompound(itemRaw);
          const modId = asString(item?.ModId) ?? asString(item?.modId);
          const modVer = asString(item?.ModVersion) ?? asString(item?.modVersion);
          if (modId) {
            collector.registerActiveMod(modId, modVer);
          }
        }
      }

      loader = detectLoader(brands, hasAuthoritativeModList);

      const dataPacks = asCompound(data.DataPacks);
      const allPacks = [
        ...(asList(dataPacks?.Enabled) ?? []),
        ...(asList(dataPacks?.Disabled) ?? []),
      ];
      for (const packRaw of allPacks) {
        const pack = asString(packRaw);
        if (!pack) continue;
        const modMatch = pack.match(/^mod(?:\/|:)([a-z0-9_.-]+)/i);
        if (modMatch) {
          collector.addEvidence(modMatch[1], 'level_dat_datapacks', 'level.dat (DataPacks)', pack, 1);
        }
      }

      const worldGen = asCompound(data.WorldGenSettings);
      const dims = asCompound(worldGen?.dimensions);
      if (dims) {
        for (const dimId of Object.keys(dims)) {
          dimensions.add(dimId);
          collector.addResourceString(dimId, 'level_dat_worldgen', 'level.dat (WorldGenSettings)');
          walkNbtStrings(dims[dimId], (text) => {
            collector.addResourceString(text, 'level_dat_worldgen', `level.dat (WorldGenSettings: ${dimId})`);
          });
        }
      }

      const gameRules = asCompound(data.GameRules);
      if (gameRules) {
        for (const key of Object.keys(gameRules)) {
          collector.addResourceString(key, 'level_dat_gamerules', 'level.dat (GameRules)');
        }
      }
    } catch {
      emitProgress('metadata', 'Warning: could not fully parse level.dat', 0, entries.length, 0, 0);
    }
  }

  for (const entry of entries) {
    if (SKIPPED_CACHE_PATTERN.test(entry.path)) {
      skippedBinaryCaches.push(entry.path);
      continue;
    }

    for (const rule of KNOWN_SIBLING_FOLDERS) {
      if (rule.match.test(entry.path)) {
        siblingFolders.add(entry.path.split('/')[0]);
        collector.addEvidence(rule.modId, 'sibling_mod_folder', entry.path.split('/')[0], entry.path, 1);
      }
    }

    const dimMatch = entry.path.match(/^dimensions\/([a-z0-9_.-]+)\/([a-z0-9_.-]+)\//i);
    if (dimMatch) {
      const ns = dimMatch[1].toLowerCase();
      const dim = dimMatch[2].toLowerCase();
      dimensions.add(`${ns}:${dim}`);
      collector.addEvidence(ns, 'dimension_folder', `dimensions/${ns}/${dim}/`, `${ns}:${dim}`, 1);
    }

    if (entry.path.startsWith('DIM-1/')) dimensions.add('minecraft:the_nether');
    if (entry.path.startsWith('DIM1/')) dimensions.add('minecraft:the_end');

    const dpMatch = entry.path.match(/^datapacks\/[^/]+\/data\/([a-z0-9_.-]+)\//i);
    if (dpMatch) {
      collector.addEvidence(dpMatch[1], 'datapacks_folder', entry.path.split('/').slice(0, 2).join('/'), entry.path, 1);
    }

    const cfgMatch = entry.path.match(/^(?:serverconfig|defaultconfigs)\/([a-z0-9_.-]+?)(?:-(?:server|common|client))?\.toml$/i);
    if (cfgMatch) {
      collector.addEvidence(cfgMatch[1], 'serverconfig', entry.path, cfgMatch[1], 1);
    }
  }

  const metadataFiles = entries.filter((e) => {
    const p = e.path;
    if (SKIPPED_CACHE_PATTERN.test(p)) return false;
    if (/^advancements\/[^/]+\.json$/i.test(p)) return true;
    if (/^stats\/[^/]+\.json$/i.test(p)) return true;
    if (/^playerdata\/(?!.*_old\.dat$)[^/]+\.dat$/i.test(p)) return true;
    if (/(?:^|\/)data\/(?!map_\d+\.dat$).+\.dat$/i.test(p) && !/(?:^|\/)datapacks\//i.test(p)) return true;
    if (/^datapacks\/[^/]+\.zip$/i.test(p)) return true;
    return false;
  });

  for (let i = 0; i < metadataFiles.length; i += 1) {
    if (callbacks.signal?.aborted) break;
    const entry = metadataFiles[i];
    try {
      const bytes = await entry.readBytes();
      if (/^advancements\//i.test(entry.path)) {
        const json = JSON.parse(decoder.decode(bytes));
        collectJsonStrings(json, (s) => collector.addResourceString(s, 'advancements', entry.path));
      } else if (/^stats\//i.test(entry.path)) {
        const json = JSON.parse(decoder.decode(bytes));
        collectJsonStrings(json, (s) => collector.addResourceString(s, 'stats', entry.path));
      } else if (/^playerdata\//i.test(entry.path)) {
        const nbt = parseNbtBytes(bytes, { skipNumericArrays: true });
        walkNbtStrings(nbt, (s) => collector.addResourceString(s, 'playerdata', entry.path));
      } else if (/^data\//i.test(entry.path) || (/(?:^|\/)data\//i.test(entry.path) && !/(?:^|\/)datapacks\//i.test(entry.path))) {
        const nbt = parseNbtBytes(bytes, { skipNumericArrays: true });
        walkNbtStrings(nbt, (s) => collector.addResourceString(s, 'global_data_dat', entry.path));
      } else if (/^datapacks\/.*\.zip$/i.test(entry.path)) {
        const dpEntries = unzipSync(bytes);
        for (const dpPath of Object.keys(dpEntries)) {
          const m = dpPath.match(/(?:^|\/)data\/([a-z0-9_.-]+)\//i);
          if (m) {
            collector.addEvidence(m[1], 'datapacks_folder', entry.path, dpPath, 1);
          }
        }
      }
    } catch {
      continue;
    }
  }

  const mcaEntries = entries.filter((e) => {
    return /(^|\/)(region|entities|poi)\/r\.-?\d+\.-?\d+\.mca$/i.test(e.path);
  });
  const mccByDir = new Map<string, Map<string, SaveFileEntry>>();
  for (const e of entries) {
    if (/(^|\/)(region|entities|poi)\/c\.-?\d+\.-?\d+\.mcc$/i.test(e.path)) {
      const idx = e.path.lastIndexOf('/');
      const dir = idx >= 0 ? e.path.slice(0, idx).toLowerCase() : '';
      const fname = idx >= 0 ? e.path.slice(idx + 1).toLowerCase() : e.path.toLowerCase();
      let bucket = mccByDir.get(dir);
      if (!bucket) {
        bucket = new Map();
        mccByDir.set(dir, bucket);
      }
      bucket.set(fname, e);
    }
  }

  const stage1Metadata: ScanMetadata = {
    levelName,
    folderName: saveFolderName,
    mcVersion,
    dataVersion,
    loader,
    dimensions: Array.from(dimensions).sort(),
    totalMcaFiles: mcaEntries.length,
    totalChunksScanned: 0,
    totalBlockEntitiesScanned: 0,
    elapsedMs: elapsed(),
    skippedBinaryCaches,
    siblingFolders: Array.from(siblingFolders),
  };

  callbacks.onPartialResult?.({
    metadata: stage1Metadata,
    mods: collector.snapshot(hasAuthoritativeModList),
  });

  let totalChunksScanned = 0;
  let totalBlockEntitiesScanned = 0;
  let filesDone = 0;
  let lastEmit = Date.now();
  let cancelled = false;

  for (let i = 0; i < mcaEntries.length; i += 1) {
    if (callbacks.signal?.aborted) {
      cancelled = true;
      break;
    }

    const entry = mcaEntries[i];
    const parts = entry.path.split('/');
    const fileName = parts[parts.length - 1];
    const folderName = parts[parts.length - 2]?.toLowerCase() ?? 'region';
    const group: McaFileGroup =
      folderName === 'entities' ? 'entities' : folderName === 'poi' ? 'poi' : 'region';

    const dimLabel = entry.path.startsWith('DIM-1/')
      ? 'minecraft:the_nether'
      : entry.path.startsWith('DIM1/')
        ? 'minecraft:the_end'
        : entry.path.match(/^dimensions\/([^/]+)\/([^/]+)\//)
          ? `${entry.path.split('/')[1]}:${entry.path.split('/')[2]}`
          : 'minecraft:overworld';

    try {
      const bytes = await entry.readBytes();
      const dirKey = entry.path.includes('/')
        ? entry.path.slice(0, entry.path.lastIndexOf('/')).toLowerCase()
        : '';
      const dirMccs = mccByDir.get(dirKey);
      let externalChunks: Map<string, Uint8Array> | undefined;
      if (dirMccs && dirMccs.size > 0) {
        externalChunks = new Map();
        for (const [mccName, mccEntry] of dirMccs.entries()) {
          try {
            externalChunks.set(mccName, await mccEntry.readBytes());
          } catch {
            continue;
          }
        }
      }
      const stats = scanMcaBytes(
        bytes,
        fileName,
        group,
        (hit) => collector.addResourceString(hit.resourceId, hit.source, hit.location),
        () => Boolean(callbacks.signal?.aborted),
        externalChunks
      );
      totalChunksScanned += stats.chunksScanned;
      totalBlockEntitiesScanned += stats.blockEntitiesScanned;
      filesDone = i + 1;
      if (callbacks.signal?.aborted) {
        cancelled = true;
        break;
      }
    } catch {
      filesDone = i + 1;
      continue;
    }

    const now = Date.now();
    if (now - lastEmit > 160 || i === mcaEntries.length - 1) {
      lastEmit = now;
      emitProgress(
        'deep_mca',
        `Scanning ${dimLabel} (${fileName})`,
        filesDone,
        mcaEntries.length,
        totalChunksScanned,
        totalBlockEntitiesScanned,
        dimLabel
      );
      await new Promise((r) => setTimeout(r, 0));
    } else if (now - lastEmit >= 16) {
      await new Promise((r) => setTimeout(r, 0));
    }
  }

  const finalMetadata: ScanMetadata = {
    levelName,
    folderName: saveFolderName,
    mcVersion,
    dataVersion,
    loader,
    dimensions: Array.from(dimensions).sort(),
    totalMcaFiles: mcaEntries.length,
    totalChunksScanned,
    totalBlockEntitiesScanned,
    elapsedMs: elapsed(),
    skippedBinaryCaches,
    siblingFolders: Array.from(siblingFolders),
  };

  const finalResult: ScanResult = {
    metadata: finalMetadata,
    mods: collector.snapshot(hasAuthoritativeModList),
  };

  emitProgress(
    cancelled ? 'cancelled' : 'complete',
    cancelled ? 'Scan cancelled — Stage 1 metadata preserved' : 'Scan complete',
    filesDone,
    mcaEntries.length,
    totalChunksScanned,
    totalBlockEntitiesScanned
  );

  return finalResult;
}
