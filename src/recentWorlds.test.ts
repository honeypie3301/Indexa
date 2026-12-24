import test from 'node:test';
import assert from 'node:assert/strict';
import {
  clearAllRecentWorlds,
  removeRecentWorldById,
  upsertRecentWorld,
  type RecentWorldRecord,
} from './recentWorlds';
import { captureDataTransferResolver, inferFolderNameFromEntries } from './scanner/dropEntries';
import type { ResolvedMod, ScanMetadata, ScanResult } from './types';

function makeMeta(idx: number, folderName?: string): ScanMetadata {
  return {
    levelName: `World ${idx}`,
    folderName: folderName ?? `world-${idx}`,
    mcVersion: '1.21.1',
    dataVersion: 3955,
    loader: 'neoforge',
    dimensions: ['minecraft:overworld'],
    totalMcaFiles: 1,
    totalChunksScanned: 4,
    totalBlockEntitiesScanned: 1,
    elapsedMs: 12,
    skippedBinaryCaches: [],
    siblingFolders: [],
  };
}

function makeMod(id: string): ResolvedMod {
  return {
    id,
    displayName: id,
    bucket: 'active',
    environment: 'both',
    totalHits: 3,
    evidence: [],
  };
}

test('upsertRecentWorld deduplicates MRU entries and caps list at 5', () => {
  let list: RecentWorldRecord[] = [];
  for (let i = 1; i <= 6; i += 1) {
    const scan: ScanResult = { metadata: makeMeta(i), mods: [makeMod(`mod_${i}`)] };
    list = upsertRecentWorld(list, scan, [makeMod(`mod_${i}`)], 'folder');
  }

  assert.equal(list.length, 5);
  assert.equal(list[0].levelName, 'World 6');
  assert.equal(list[4].levelName, 'World 2');

  // Re-opening World 3 promotes it to the top without duplicating
  const scan3: ScanResult = { metadata: makeMeta(3), mods: [makeMod('mod_3'), makeMod('mod_3b')] };
  list = upsertRecentWorld(list, scan3, scan3.mods as ResolvedMod[], 'folder');
  assert.equal(list.length, 5);
  assert.equal(list[0].levelName, 'World 3');
  assert.equal(list[0].modCount, 2);

  list = removeRecentWorldById(list, list[0].id);
  assert.equal(list.length, 4);
  assert.equal(clearAllRecentWorlds().length, 0);
});

test('inferFolderNameFromEntries extracts root save folder and resolver handles directory trees', async () => {
  assert.equal(
    inferFolderNameFromEntries([
      { path: 'MyWorld/level.dat', size: 10, readBytes: async () => new Uint8Array() },
      { path: 'MyWorld/region/r.0.0.mca', size: 20, readBytes: async () => new Uint8Array() },
    ]),
    'MyWorld'
  );

  const mockLevelBytes = new Uint8Array([1, 2, 3]);
  const mockFile = new File([mockLevelBytes], 'level.dat');
  let readBatchCalls = 0;

  const mockDt = {
    files: [new File([], 'SurvivalSave')],
    items: [
      {
        webkitGetAsEntry: () => ({
          isFile: false,
          isDirectory: true,
          name: 'SurvivalSave',
          fullPath: '/SurvivalSave',
          createReader: () => ({
            readEntries: (cb: (entries: unknown[]) => void) => {
              readBatchCalls += 1;
              if (readBatchCalls === 1) {
                cb([
                  {
                    isFile: true,
                    isDirectory: false,
                    name: 'level.dat',
                    fullPath: '/SurvivalSave/level.dat',
                    file: (ok: (f: File) => void) => ok(mockFile),
                  },
                ]);
              } else {
                cb([]);
              }
            },
          }),
        }),
      },
    ],
  } as unknown as DataTransfer;

  const resolver = captureDataTransferResolver(mockDt);
  const payload = await resolver();
  assert.ok(payload);
  assert.equal(payload.kind, 'entries');
  if (payload.kind === 'entries') {
    assert.equal(payload.folderName, 'SurvivalSave');
    assert.equal(payload.entries.length, 1);
    assert.equal(payload.entries[0].path, 'SurvivalSave/level.dat');
  }
});
