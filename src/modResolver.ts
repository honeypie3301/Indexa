import { isTauriApp, tauriCurseForgeSearch } from './desktopBridge';
import { MODRINTH_SLUG_HINTS, isLikelyClientOnly, normalizeModId } from './scanner/filters';
import type { DetectedMod, ModPlatformLink, ResolvedMod, ScanMetadata } from './types';

const MODRINTH_API = 'https://api.modrinth.com/v2';
const CACHE_STORAGE_KEY = 'indexa_resolver_cache_v3';
const CACHE_TTL_MS = 1000 * 60 * 60 * 24 * 14;
const MAX_CACHE_ENTRIES = 400;
const MAX_CACHED_SUMMARY_CHARS = 180;
const MAX_CONCURRENCY = 4;

interface CacheEntry {
  timestamp: number;
  link: ModPlatformLink | null;
}

type CacheMap = Record<string, CacheEntry>;

const memoryCache = new Map<string, CacheEntry>();
let storageLoaded = false;

function compactCachedLink(link: ModPlatformLink | null): ModPlatformLink | null {
  if (!link) return null;
  const cleanSummary = link.summary.trim();
  const shortSummary =
    cleanSummary.length > MAX_CACHED_SUMMARY_CHARS
      ? `${cleanSummary.slice(0, MAX_CACHED_SUMMARY_CHARS - 1).trimEnd()}…`
      : cleanSummary;
  return {
    provider: link.provider,
    projectId: link.projectId,
    slug: link.slug,
    title: link.title,
    summary: shortSummary,
    url: link.url,
    downloads: link.downloads,
    environment: link.environment,
    matchConfidence: link.matchConfidence,
    requiredDependencies: link.requiredDependencies.slice(0, 8),
  };
}

function loadCache(): void {
  if (storageLoaded) return;
  storageLoaded = true;
  if (typeof localStorage === 'undefined') return;
  try {
    const raw = localStorage.getItem(CACHE_STORAGE_KEY);
    if (!raw) return;
    const parsed = JSON.parse(raw) as CacheMap;
    const now = Date.now();
    for (const [k, v] of Object.entries(parsed)) {
      if (v && v.link && typeof v.timestamp === 'number' && now - v.timestamp < CACHE_TTL_MS) {
        memoryCache.set(k, { timestamp: v.timestamp, link: compactCachedLink(v.link) });
      }
    }
  } catch {
    // ignore storage errors
  }
}

export function setCacheEntryForTest(key: string, link: ModPlatformLink | null, timestamp = Date.now()): void {
  loadCache();
  memoryCache.set(key, { timestamp, link: compactCachedLink(link) });
}

export function saveCache(): void {
  if (typeof localStorage === 'undefined') return;
  try {
    const now = Date.now();
    const entries = Array.from(memoryCache.entries())
      .filter(([, v]) => Boolean(v.link) && now - v.timestamp < CACHE_TTL_MS)
      .sort((a, b) => b[1].timestamp - a[1].timestamp)
      .slice(0, MAX_CACHE_ENTRIES);

    if (entries.length === 0) {
      localStorage.removeItem(CACHE_STORAGE_KEY);
      return;
    }

    let limit = entries.length;
    while (limit > 0) {
      const obj: CacheMap = {};
      for (let i = 0; i < limit; i += 1) {
        const [k, v] = entries[i];
        obj[k] = { timestamp: v.timestamp, link: compactCachedLink(v.link) };
      }
      try {
        localStorage.setItem(CACHE_STORAGE_KEY, JSON.stringify(obj));
        return;
      } catch {
        limit = Math.floor(limit / 2);
      }
    }
  } catch {
    // ignore quota errors
  }
}

export function getResolverCacheStats(): { entries: number; bytes: number } {
  loadCache();
  if (typeof localStorage === 'undefined') {
    let entries = 0;
    for (const v of memoryCache.values()) {
      if (v.link) entries += 1;
    }
    return { entries, bytes: 0 };
  }
  try {
    const raw = localStorage.getItem(CACHE_STORAGE_KEY);
    if (!raw) return { entries: 0, bytes: 0 };
    const parsed = JSON.parse(raw) as CacheMap;
    return { entries: Object.keys(parsed).length, bytes: raw.length };
  } catch {
    return { entries: 0, bytes: 0 };
  }
}

export function clearResolverCache(): void {
  memoryCache.clear();
  if (typeof localStorage !== 'undefined') {
    try {
      localStorage.removeItem(CACHE_STORAGE_KEY);
    } catch {
      // ignore
    }
  }
}

export function scoreModCandidate(params: {
  queryId: string;
  candidateSlug: string;
  candidateTitle: string;
  versionAndLoaderConfirmed: boolean;
  downloads?: number;
}): number {
  const qLower = params.queryId.trim().toLowerCase();
  const sLower = params.candidateSlug.trim().toLowerCase();
  const tLower = params.candidateTitle.trim().toLowerCase();
  const hintSlug = MODRINTH_SLUG_HINTS[qLower];
  const qNorm = normalizeModId(hintSlug ?? qLower);
  const sNorm = normalizeModId(sLower);
  const tNorm = normalizeModId(tLower);

  let identityScore = 0;
  if (
    qLower === sLower ||
    qLower === sLower.replace(/-/g, '_') ||
    (hintSlug && sLower === hintSlug)
  ) {
    identityScore = 0.55;
  } else if (qNorm && (qNorm === sNorm || qNorm === tNorm)) {
    identityScore = 0.45;
  } else if (qNorm && qNorm.length >= 4 && (sNorm.startsWith(qNorm) || tNorm.startsWith(qNorm))) {
    identityScore = 0.4;
  } else if (qNorm && qNorm.length >= 5 && (sNorm.includes(qNorm) || tNorm.includes(qNorm))) {
    identityScore = 0.3;
  } else {
    return 0;
  }

  let score = identityScore;
  if (params.versionAndLoaderConfirmed) {
    score += 0.25;
  }

  if (params.downloads && params.downloads > 0) {
    const boost = Math.min(0.15, Math.log10(params.downloads + 1) * 0.02);
    score += boost;
  }

  return Math.min(1, Number(score.toFixed(4)));
}

export function confidenceFromScore(score: number): ModPlatformLink['matchConfidence'] {
  if (score >= 0.8) return 'exact';
  if (score >= 0.55) return 'high';
  if (score >= 0.35) return 'medium';
  return 'low';
}

export function mapModrinthEnvironment(
  clientSide?: string,
  serverSide?: string
): ModPlatformLink['environment'] {
  const c = (clientSide ?? '').toLowerCase();
  const s = (serverSide ?? '').toLowerCase();
  if (c === 'required' && s === 'unsupported') return 'client';
  if (s === 'required' && c === 'unsupported') return 'server';
  if (c === 'required' && (s === 'required' || s === 'optional')) return 'both';
  if (c === 'optional' && s === 'required') return 'both';
  if (c === 'optional' && s === 'optional') return 'both';
  return 'unknown';
}

function curseForgeLoaderEnum(loader: ScanMetadata['loader']): number | null {
  switch (loader) {
    case 'forge':
      return 1;
    case 'fabric':
      return 4;
    case 'quilt':
      return 5;
    case 'neoforge':
      return 6;
    default:
      return null;
  }
}

async function fetchWithRetry(
  url: string,
  signal?: AbortSignal,
  maxRetries = 2
): Promise<Response> {
  let attempt = 0;
  while (true) {
    const timeoutController = new AbortController();
    const timer = setTimeout(() => timeoutController.abort(), 8000);
    const onAbort = () => timeoutController.abort();
    signal?.addEventListener('abort', onAbort);
    try {
      const res = await fetch(url, { signal: timeoutController.signal });
      if (res.status === 429 && attempt < maxRetries) {
        const retryAfter = Number(res.headers.get('Retry-After') ?? '0');
        const waitMs =
          Number.isFinite(retryAfter) && retryAfter > 0
            ? Math.min(5000, retryAfter * 1000)
            : 400 * Math.pow(2, attempt);
        attempt += 1;
        await new Promise((r) => setTimeout(r, waitMs));
        continue;
      }
      return res;
    } finally {
      clearTimeout(timer);
      signal?.removeEventListener('abort', onAbort);
    }
  }
}

interface ModrinthHit {
  project_id: string;
  slug: string;
  title: string;
  description: string;
  downloads: number;
  icon_url?: string;
  client_side?: string;
  server_side?: string;
  versions?: string[];
  categories?: string[];
}

interface ModrinthProjectDetail {
  id: string;
  slug: string;
  title: string;
  description: string;
  downloads: number;
  icon_url?: string;
  client_side?: string;
  server_side?: string;
  game_versions?: string[];
  loaders?: string[];
}

interface ModrinthVersion {
  dependencies?: Array<{
    project_id?: string | null;
    dependency_type?: string;
  }>;
}

async function fetchRequiredDeps(
  projectId: string,
  mcVersion: string,
  loader: ScanMetadata['loader'],
  signal?: AbortSignal
): Promise<string[]> {
  const hasSpecificVersion = mcVersion && mcVersion !== 'Unknown';
  const hasSpecificLoader = loader !== 'unknown' && loader !== 'vanilla';
  if (!hasSpecificVersion && !hasSpecificLoader) return [];
  const params = new URLSearchParams();
  if (hasSpecificVersion) params.set('game_versions', JSON.stringify([mcVersion]));
  if (hasSpecificLoader) params.set('loaders', JSON.stringify([loader]));
  try {
    const vRes = await fetchWithRetry(
      `${MODRINTH_API}/project/${encodeURIComponent(projectId)}/version?${params.toString()}`,
      signal,
      1
    );
    if (!vRes.ok) return [];
    const versions = (await vRes.json()) as ModrinthVersion[];
    const deps = new Set<string>();
    for (const d of versions[0]?.dependencies ?? []) {
      if (d.dependency_type === 'required' && d.project_id) {
        deps.add(d.project_id);
      }
    }
    return Array.from(deps);
  } catch {
    return [];
  }
}

async function lookupModrinth(
  modId: string,
  mcVersion: string,
  loader: ScanMetadata['loader'],
  signal?: AbortSignal
): Promise<{ link: ModPlatformLink | null; reachable: boolean }> {
  loadCache();
  const cacheKey = `modrinth|${normalizeModId(modId)}|${mcVersion}|${loader}`;
  const cached = memoryCache.get(cacheKey);
  if (cached) {
    return { link: cached.link, reachable: true };
  }

  const lowerId = modId.trim().toLowerCase();
  const hintSlug = MODRINTH_SLUG_HINTS[lowerId];
  const candidateSlugs = Array.from(
    new Set([hintSlug, lowerId.replace(/^mr_/, ''), lowerId.replace(/^mr_/, '').replace(/_/g, '-')].filter((s): s is string => Boolean(s)))
  );

  const hasSpecificVersion = mcVersion && mcVersion !== 'Unknown';
  const hasSpecificLoader = loader !== 'unknown' && loader !== 'vanilla';

  for (const slug of candidateSlugs) {
    try {
      const directRes = await fetchWithRetry(
        `${MODRINTH_API}/project/${encodeURIComponent(slug)}`,
        signal,
        1
      );
      if (directRes.ok) {
        const proj = (await directRes.json()) as ModrinthProjectDetail;
        const confirmsVer = Boolean(
          (!hasSpecificVersion || proj.game_versions?.includes(mcVersion)) &&
            (!hasSpecificLoader || proj.loaders?.includes(loader))
        );
        const score = scoreModCandidate({
          queryId: modId,
          candidateSlug: proj.slug,
          candidateTitle: proj.title,
          versionAndLoaderConfirmed: confirmsVer,
          downloads: proj.downloads,
        });
        if (score >= 0.45) {
          const requiredDependencies = await fetchRequiredDeps(proj.id, mcVersion, loader, signal);
          const link: ModPlatformLink = {
            provider: 'modrinth',
            projectId: proj.id,
            slug: proj.slug,
            title: proj.title,
            summary: proj.description,
            url: `https://modrinth.com/mod/${proj.slug}`,
            iconUrl: proj.icon_url,
            downloads: proj.downloads,
            environment: mapModrinthEnvironment(proj.client_side, proj.server_side),
            matchConfidence: confidenceFromScore(score),
            requiredDependencies,
          };
          memoryCache.set(cacheKey, { timestamp: Date.now(), link: compactCachedLink(link) });
          return { link, reachable: true };
        }
      }
    } catch {
      return { link: null, reachable: false };
    }
  }

  const queryTerm = (hintSlug ?? lowerId.replace(/^mr_/, '')).replace(/[_-]+/g, ' ');
  const facets: string[][] = [['project_type:mod']];
  if (hasSpecificVersion) {
    facets.push([`versions:${mcVersion}`]);
  }
  if (hasSpecificLoader) {
    facets.push([`categories:${loader}`]);
  }

  const buildUrl = (useFacets: string[][]) =>
    `${MODRINTH_API}/search?query=${encodeURIComponent(queryTerm)}&facets=${encodeURIComponent(
      JSON.stringify(useFacets)
    )}&index=downloads&limit=8`;

  try {
    let res = await fetchWithRetry(buildUrl(facets), signal);
    if (!res.ok) {
      return { link: null, reachable: false };
    }
    let data = (await res.json()) as { hits?: ModrinthHit[] };
    let hits = data.hits ?? [];
    let versionConfirmed = hasSpecificVersion && hasSpecificLoader;

    if (hits.length === 0 && facets.length > 1) {
      versionConfirmed = false;
      res = await fetchWithRetry(buildUrl([['project_type:mod']]), signal);
      if (res.ok) {
        data = (await res.json()) as { hits?: ModrinthHit[] };
        hits = data.hits ?? [];
      }
    }

    if (hits.length === 0) {
      memoryCache.set(cacheKey, { timestamp: Date.now(), link: null });
      return { link: null, reachable: true };
    }

    let bestHit: ModrinthHit | null = null;
    let bestScore = -1;

    for (const hit of hits) {
      const confirmsVer =
        versionConfirmed ||
        Boolean(
          hasSpecificVersion &&
            hit.versions?.includes(mcVersion) &&
            (!hasSpecificLoader || hit.categories?.includes(loader))
        );
      const score = scoreModCandidate({
        queryId: modId,
        candidateSlug: hit.slug,
        candidateTitle: hit.title,
        versionAndLoaderConfirmed: confirmsVer,
        downloads: hit.downloads,
      });
      if (score > bestScore) {
        bestScore = score;
        bestHit = hit;
      }
    }

    if (!bestHit || bestScore < 0.4) {
      memoryCache.set(cacheKey, { timestamp: Date.now(), link: null });
      return { link: null, reachable: true };
    }

    const requiredDependencies = await fetchRequiredDeps(bestHit.project_id, mcVersion, loader, signal);

    const link: ModPlatformLink = {
      provider: 'modrinth',
      projectId: bestHit.project_id,
      slug: bestHit.slug,
      title: bestHit.title,
      summary: bestHit.description,
      url: `https://modrinth.com/mod/${bestHit.slug}`,
      iconUrl: bestHit.icon_url,
      downloads: bestHit.downloads,
      environment: mapModrinthEnvironment(bestHit.client_side, bestHit.server_side),
      matchConfidence: confidenceFromScore(bestScore),
      requiredDependencies,
    };

    memoryCache.set(cacheKey, { timestamp: Date.now(), link: compactCachedLink(link) });
    return { link, reachable: true };
  } catch {
    return { link: null, reachable: false };
  }
}

interface CurseForgeMod {
  id: number;
  slug: string;
  name: string;
  summary: string;
  downloadCount?: number;
  links?: { websiteUrl?: string };
  logo?: { url?: string };
  latestFilesIndexes?: Array<{ gameVersion?: string; modLoader?: number }>;
  latestFiles?: Array<{
    dependencies?: Array<{ modId: number; relationType: number }>;
  }>;
}

export function normalizeCurseForgeInput(raw?: string): {
  mode: 'none' | 'proxy' | 'apikey';
  value: string;
} {
  const cleaned = (raw ?? '').trim().replace(/^["']+|["']+$/g, '').trim();
  if (!cleaned) return { mode: 'none', value: '' };
  if (/^https?:\/\//i.test(cleaned)) {
    return { mode: 'proxy', value: cleaned.replace(/\/+$/, '') };
  }
  return { mode: 'apikey', value: cleaned };
}

export async function lookupCurseForge(
  modId: string,
  mcVersion: string,
  loader: ScanMetadata['loader'],
  proxyOrKey?: string,
  signal?: AbortSignal
): Promise<{ link: ModPlatformLink | null; reachable: boolean }> {
  const cfInput = normalizeCurseForgeInput(proxyOrKey);
  if (cfInput.mode === 'none') {
    return { link: null, reachable: false };
  }
  if (cfInput.mode === 'apikey' && !isTauriApp()) {
    // Raw API keys require the desktop Tauri runtime (Rust bypasses browser CORS).
    return { link: null, reachable: false };
  }

  loadCache();
  const keyTag =
    cfInput.mode === 'proxy'
      ? cfInput.value
      : `direct:${cfInput.value.slice(-8)}`;
  const cacheKey = `curseforge|${keyTag}|${normalizeModId(modId)}|${mcVersion}|${loader}`;
  const cached = memoryCache.get(cacheKey);
  if (cached) {
    return { link: cached.link, reachable: true };
  }

  const queryTerm = modId.replace(/^mr_/, '').replace(/[_-]+/g, ' ');
  const loaderEnum = curseForgeLoaderEnum(loader);

  try {
    let payload: { data?: CurseForgeMod[] };
    let versionConfirmed = Boolean(mcVersion && mcVersion !== 'Unknown' && loaderEnum !== null);
    if (cfInput.mode === 'apikey') {
      payload = await tauriCurseForgeSearch<{ data?: CurseForgeMod[] }>({
        apiKey: cfInput.value,
        query: queryTerm,
        mcVersion: mcVersion && mcVersion !== 'Unknown' ? mcVersion : undefined,
        modLoaderType: loaderEnum,
      });
      if ((payload.data?.length ?? 0) === 0 && (mcVersion !== 'Unknown' || loaderEnum !== null)) {
        versionConfirmed = false;
        payload = await tauriCurseForgeSearch<{ data?: CurseForgeMod[] }>({
          apiKey: cfInput.value,
          query: queryTerm,
          mcVersion: undefined,
          modLoaderType: null,
        });
      }
    } else {
      const fetchProxy = async (withFilters: boolean): Promise<{ data?: CurseForgeMod[] } | null> => {
        const params = new URLSearchParams({
          gameId: '432',
          classId: '6',
          searchFilter: queryTerm,
          pageSize: '8',
        });
        if (withFilters) {
          if (mcVersion && mcVersion !== 'Unknown') {
            params.set('gameVersion', mcVersion);
          }
          if (loaderEnum !== null) {
            params.set('modLoaderType', String(loaderEnum));
          }
        }
        const res = await fetchWithRetry(`${cfInput.value}/mods/search?${params.toString()}`, signal, 1);
        if (!res.ok) return null;
        return (await res.json()) as { data?: CurseForgeMod[] };
      };
      const first = await fetchProxy(true);
      if (!first) {
        return { link: null, reachable: false };
      }
      payload = first;
      if ((payload.data?.length ?? 0) === 0 && (mcVersion !== 'Unknown' || loaderEnum !== null)) {
        versionConfirmed = false;
        const fallback = await fetchProxy(false);
        if (fallback) payload = fallback;
      }
    }
    const items = payload.data ?? [];
    if (items.length === 0) {
      memoryCache.set(cacheKey, { timestamp: Date.now(), link: null });
      return { link: null, reachable: true };
    }

    let best: CurseForgeMod | null = null;
    let bestScore = -1;
    for (const item of items) {
      const score = scoreModCandidate({
        queryId: modId,
        candidateSlug: item.slug,
        candidateTitle: item.name,
        versionAndLoaderConfirmed: versionConfirmed,
        downloads: item.downloadCount,
      });
      if (score > bestScore) {
        bestScore = score;
        best = item;
      }
    }

    if (!best || bestScore < 0.28) {
      memoryCache.set(cacheKey, { timestamp: Date.now(), link: null });
      return { link: null, reachable: true };
    }

    const reqDeps = Array.from(
      new Set(
        (best.latestFiles?.[0]?.dependencies ?? [])
          .filter((d) => d.relationType === 3)
          .map((d) => String(d.modId))
      )
    );

    const link: ModPlatformLink = {
      provider: 'curseforge',
      projectId: String(best.id),
      slug: best.slug,
      title: best.name,
      summary: best.summary,
      url: best.links?.websiteUrl ?? `https://www.curseforge.com/minecraft/mc-mods/${best.slug}`,
      iconUrl: best.logo?.url,
      downloads: best.downloadCount,
      environment: isLikelyClientOnly(best.slug) ? 'client' : 'unknown',
      matchConfidence: confidenceFromScore(bestScore),
      requiredDependencies: reqDeps,
    };

    memoryCache.set(cacheKey, { timestamp: Date.now(), link: compactCachedLink(link) });
    return { link, reachable: true };
  } catch {
    return { link: null, reachable: false };
  }
}

export function formatDisplayName(id: string): string {
  return id
    .replace(/^mr_/, '')
    .split(/[_-]+/)
    .filter(Boolean)
    .map((part) => (part.length <= 3 ? part.toUpperCase() : part[0].toUpperCase() + part.slice(1)))
    .join(' ');
}

export interface ResolveOptions {
  curseforgeProxyUrl?: string;
  signal?: AbortSignal;
  onProgress?: (done: number, total: number, currentModId: string) => void;
  onUpdate?: (mods: ResolvedMod[]) => void;
}

export function toInitialResolvedMods(mods: DetectedMod[]): ResolvedMod[] {
  return mods.map((m) => ({
    ...m,
    displayName: formatDisplayName(m.id),
    environment: isLikelyClientOnly(m.id) ? 'client' : 'unknown',
  }));
}

export async function resolveMods(
  mods: DetectedMod[],
  metadata: ScanMetadata,
  options: ResolveOptions = {}
): Promise<ResolvedMod[]> {
  const results = toInitialResolvedMods(mods);
  const existingProjectIds = new Set<string>();
  const existingNormIds = new Set<string>(mods.map((m) => normalizeModId(m.id)));
  const pendingDepIds = new Set<string>();

  let index = 0;
  let completed = 0;
  let aborted = false;

  const worker = async () => {
    while (index < results.length) {
      if (options.signal?.aborted) {
        aborted = true;
        return;
      }
      const currentIdx = index;
      index += 1;
      const mod = results[currentIdx];

      const [mr, cf] = await Promise.all([
        lookupModrinth(mod.id, metadata.mcVersion, metadata.loader, options.signal),
        lookupCurseForge(
          mod.id,
          metadata.mcVersion,
          metadata.loader,
          options.curseforgeProxyUrl,
          options.signal
        ),
      ]);

      const next: ResolvedMod = { ...mod };
      if (mr.link) {
        next.modrinth = mr.link;
        next.displayName = mr.link.title;
        next.environment = mr.link.environment;
        existingProjectIds.add(mr.link.projectId);
        existingNormIds.add(normalizeModId(mr.link.slug));
        if (next.bucket === 'active') {
          for (const depId of mr.link.requiredDependencies) {
            pendingDepIds.add(depId);
          }
        }
      }
      if (cf.link) {
        next.curseforge = cf.link;
        if (!mr.link) {
          next.displayName = cf.link.title;
          if (cf.link.environment !== 'unknown') next.environment = cf.link.environment;
        }
      }
      if ((mr.link || cf.link) && next.bucket === 'unresolved') {
        next.bucket = 'historical_removed';
      } else if (!mr.link && !cf.link && mr.reachable && next.bucket !== 'active') {
        next.bucket = 'unresolved';
      }

      results[currentIdx] = next;
      completed += 1;
      options.onProgress?.(completed, results.length, mod.id);
      if (completed % 3 === 0 || completed === results.length) {
        options.onUpdate?.([...results]);
      }
    }
  };

  await Promise.all(Array.from({ length: Math.min(MAX_CONCURRENCY, results.length || 1) }, worker));

  if (!aborted && pendingDepIds.size > 0) {
    const missingDeps = Array.from(pendingDepIds).filter((id) => !existingProjectIds.has(id)).slice(0, 12);
    if (missingDeps.length > 0) {
      try {
        const res = await fetchWithRetry(
          `${MODRINTH_API}/projects?ids=${encodeURIComponent(JSON.stringify(missingDeps))}`,
          options.signal,
          1
        );
        if (res.ok) {
          const projects = (await res.json()) as Array<{
            id: string;
            slug: string;
            title: string;
            description: string;
            downloads?: number;
            icon_url?: string;
            client_side?: string;
            server_side?: string;
          }>;
          for (const proj of projects) {
            if (existingNormIds.has(normalizeModId(proj.slug))) continue;
            existingNormIds.add(normalizeModId(proj.slug));
            results.push({
              id: proj.slug,
              bucket: 'required_dependency',
              totalHits: 0,
              displayName: proj.title,
              environment: mapModrinthEnvironment(proj.client_side, proj.server_side),
              evidence: [
                {
                  source: 'level_dat_modlist',
                  location: 'Modrinth dependency graph',
                  hitCount: 1,
                  samples: [`required:${proj.id}`],
                },
              ],
              modrinth: {
                provider: 'modrinth',
                projectId: proj.id,
                slug: proj.slug,
                title: proj.title,
                summary: proj.description,
                url: `https://modrinth.com/mod/${proj.slug}`,
                iconUrl: proj.icon_url,
                downloads: proj.downloads,
                environment: mapModrinthEnvironment(proj.client_side, proj.server_side),
                matchConfidence: 'exact',
                requiredDependencies: [],
              },
            });
          }
        }
      } catch {
        // non-fatal dependency hydration failure
      }
    }
  }

  saveCache();
  options.onUpdate?.([...results]);
  return results;
}
