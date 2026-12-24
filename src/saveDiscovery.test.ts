import test from 'node:test';
import assert from 'node:assert/strict';
import { gzipSync } from 'fflate';
import { encodeNbtCompound, nbt } from './scanner/nbtWriter';
import {
  discoverWorldsFromEntries,
  inferLauncherLabel,
  peekLevelDatSummary,
} from './saveDiscovery';
import {
  clearResolverCache,
  getResolverCacheStats,
  saveCache,
  setCacheEntryForTest,
} from './modResolver';
import type { ModPlatformLink, SaveFileEntry } from './types';

function makeLevelDatBytes(levelName: string, mcVersion: string): Uint8Array {
  const raw = encodeNbtCompound({
    Data: nbt.compound({
      LevelName: nbt.str(levelName),
      Version: nbt.compound({
        Name: nbt.str(mcVersion),
      }),
    }),
  });
  return gzipSync(raw);
}

test('inferLauncherLabel identifies official, modded, cracked, and legacy launcher paths', () => {
  assert.equal(
    inferLauncherLabel(['ModrinthApp', 'profiles', 'BMC4', 'saves']),
    'Modrinth (BMC4)'
  );
  assert.equal(
    inferLauncherLabel(['curseforge', 'minecraft', 'Instances', 'AllTheMods', 'saves']),
    'CurseForge (AllTheMods)'
  );
  assert.equal(
    inferLauncherLabel(['PrismLauncher', 'instances', 'Create121', '.minecraft', 'saves']),
    'Prism (Create121)'
  );
  assert.equal(
    inferLauncherLabel(['PollyMC', 'instances', 'OfflinePack', 'minecraft', 'saves']),
    'PollyMC (OfflinePack)'
  );
  assert.equal(
    inferLauncherLabel(['UltimMC', 'instances', 'OldPack', '.minecraft', 'saves']),
    'UltimMC (OldPack)'
  );
  assert.equal(
    inferLauncherLabel(['FjordLauncher', 'instances', 'ElyByPack', '.minecraft', 'saves']),
    'Fjord (ElyByPack)'
  );
  assert.equal(
    inferLauncherLabel(['.tlauncher', 'legacy', 'Minecraft', 'game', 'saves']),
    'Legacy Launcher'
  );
  assert.equal(
    inferLauncherLabel(['.minecraft', 'versions', '1.20.1-Forge', 'saves']),
    'Versioned (1.20.1-Forge)'
  );
  assert.equal(
    inferLauncherLabel(['.sklauncher', 'instances', 'Fabric121', 'saves']),
    'Instance (Fabric121)'
  );
  assert.equal(inferLauncherLabel(['.minecraft', 'saves']), '.minecraft');
});

test('peekLevelDatSummary and discoverWorldsFromEntries handle single and multi-world trees', async () => {
  const survivalBytes = makeLevelDatBytes('Survival Alpha', '1.21.1');
  const creativeBytes = makeLevelDatBytes('Redstone Lab', '1.20.4');

  assert.deepEqual(peekLevelDatSummary(survivalBytes, 'fallback_dir'), {
    levelName: 'Survival Alpha',
    mcVersion: '1.21.1',
  });
  assert.deepEqual(peekLevelDatSummary(new Uint8Array([1, 2, 3]), 'fallback_dir'), {
    levelName: 'fallback_dir',
    mcVersion: 'Unknown',
  });

  const singleEntries: SaveFileEntry[] = [
    { path: 'MyWorld/level.dat', size: survivalBytes.length, readBytes: async () => survivalBytes },
  ];
  const singleRes = await discoverWorldsFromEntries(singleEntries);
  assert.equal(singleRes.mode, 'single');

  const multiEntries: SaveFileEntry[] = [
    {
      path: '.minecraft/saves/survival_one/level.dat',
      size: survivalBytes.length,
      readBytes: async () => survivalBytes,
    },
    {
      path: '.minecraft/saves/survival_one/region/r.0.0.mca',
      size: 16,
      readBytes: async () => new Uint8Array(16),
    },
    {
      path: '.minecraft/versions/1.20.4-Fabric/saves/redstone_lab/level.dat',
      size: creativeBytes.length,
      readBytes: async () => creativeBytes,
    },
  ];

  const multiRes = await discoverWorldsFromEntries(multiEntries);
  assert.equal(multiRes.mode, 'multi');
  if (multiRes.mode === 'multi') {
    assert.equal(multiRes.worlds.length, 2);
    assert.equal(multiRes.worlds[0].levelName, 'Redstone Lab');
    assert.equal(multiRes.worlds[0].folderName, 'redstone_lab');
    assert.equal(multiRes.worlds[0].launcherLabel, 'Versioned (1.20.4-Fabric)');
    assert.equal(multiRes.worlds[1].levelName, 'Survival Alpha');
    assert.equal(multiRes.worlds[1].launcherLabel, '.minecraft');

    const sliced = await multiRes.worlds[1].loadEntries();
    assert.equal(sliced.length, 2);
    assert.equal(sliced[0].path, 'survival_one/level.dat');
    assert.equal(sliced[1].path, 'survival_one/region/r.0.0.mca');
  }
});

test('modResolver compacts persistent lookup cache and supports clearing', () => {
  const store = new Map<string, string>();
  const mockStorage = {
    getItem: (k: string) => store.get(k) ?? null,
    setItem: (k: string, v: string) => {
      store.set(k, v);
    },
    removeItem: (k: string) => {
      store.delete(k);
    },
    clear: () => {
      store.clear();
    },
    key: (i: number) => Array.from(store.keys())[i] ?? null,
    get length() {
      return store.size;
    },
  };
  Object.defineProperty(globalThis, 'localStorage', {
    value: mockStorage,
    configurable: true,
    writable: true,
  });

  clearResolverCache();
  assert.deepEqual(getResolverCacheStats(), { entries: 0, bytes: 0 });

  const longSummary = 'A'.repeat(240);
  const sampleLink: ModPlatformLink = {
    provider: 'modrinth',
    projectId: 'proj1',
    slug: 'create',
    title: 'Create',
    summary: longSummary,
    url: 'https://modrinth.com/mod/create',
    iconUrl: 'https://cdn.modrinth.com/icon.png',
    downloads: 123456,
    environment: 'both',
    matchConfidence: 'exact',
    requiredDependencies: ['d1', 'd2', 'd3', 'd4', 'd5', 'd6', 'd7', 'd8', 'd9', 'd10'],
  };

  setCacheEntryForTest('mr:create:1.21.1:neoforge:', sampleLink);
  setCacheEntryForTest('mr:missing:1.21.1:neoforge:', null);
  saveCache();

  const stats = getResolverCacheStats();
  assert.equal(stats.entries, 1);
  assert.ok(stats.bytes > 0);

  const rawSaved = store.get('indexa_resolver_cache_v2') ?? '';
  const parsed = JSON.parse(rawSaved) as Record<string, { link: ModPlatformLink }>;
  const savedLink = parsed['mr:create:1.21.1:neoforge:'].link;
  assert.equal(savedLink.summary.length <= 180, true);
  assert.equal(savedLink.iconUrl, undefined);
  assert.equal(savedLink.requiredDependencies.length, 8);

  clearResolverCache();
  assert.deepEqual(getResolverCacheStats(), { entries: 0, bytes: 0 });
});
