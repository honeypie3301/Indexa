import test from 'node:test';
import assert from 'node:assert/strict';
import { zipSync } from 'fflate';
import { clampMenuPosition } from '../contextMenuLayout';
import {
  confidenceFromScore,
  lookupCurseForge,
  mapModrinthEnvironment,
  scoreModCandidate,
} from '../modResolver';
import { createDemoSaveEntries } from './demoWorld';
import { entriesFromZipBytes, runTwoStageSaveScan } from './engine';
import { parseValidResourceLocation } from './filters';

test('zero binary false positives on packed block_states long arrays', async () => {
  const result = await runTwoStageSaveScan(createDemoSaveEntries());
  const ids = result.mods.map((m) => m.id);
  assert.equal(ids.includes('xyzzy'), false);
  assert.equal(result.metadata.levelName, 'Eldergrove Survival');
  assert.equal(result.metadata.mcVersion, '1.21.1');
  assert.equal(result.metadata.loader, 'neoforge');
  assert.ok(result.metadata.skippedBinaryCaches?.includes('DistantHorizons.sqlite'));
});

test('recursive storage block and backpack NBT extraction captures nested items', async () => {
  const result = await runTwoStageSaveScan(createDemoSaveEntries());
  const mekanism = result.mods.find((m) => m.id === 'mekanism');
  assert.ok(mekanism, 'expected mekanism from nested shulker inside chest + random_sequences');
  const containerEv = mekanism.evidence.find(
    (e) => e.source === 'block_entity_container' || e.source === 'block_entity_component'
  );
  assert.ok(containerEv?.samples.includes('mekanism:atomic_disassembler'));

  const botania = result.mods.find((m) => m.id === 'botania');
  assert.ok(botania, 'expected botania from barrel');
  assert.ok(botania.evidence.some((e) => e.location.includes('minecraft:barrel')));

  const quark = result.mods.find((m) => m.id === 'quark');
  assert.ok(quark, 'expected quark from sophisticatedbackpacks.dat');
  assert.ok(quark.evidence.some((e) => e.location === 'data/sophisticatedbackpacks.dat'));
});

test('historical_removed mods are strictly separated from active mods', async () => {
  const result = await runTwoStageSaveScan(createDemoSaveEntries());
  const mekanism = result.mods.find((m) => m.id === 'mekanism');
  assert.equal(mekanism?.bucket, 'historical_removed');

  const alexscaves = result.mods.find((m) => m.id === 'alexscaves');
  assert.equal(alexscaves?.bucket, 'historical_removed');

  const supplementaries = result.mods.find((m) => m.id === 'supplementaries');
  assert.equal(supplementaries?.bucket, 'historical_removed');

  const create = result.mods.find((m) => m.id === 'create');
  assert.equal(create?.bucket, 'active');
  assert.equal(create?.detectedVersion, '6.0.2');
});

test('alias deduplication merges nova_structures into mr_dungeons_andtaverns and collapses fabric submodules', async () => {
  const result = await runTwoStageSaveScan(createDemoSaveEntries());
  assert.equal(
    result.mods.some((m) => m.id === 'nova_structures'),
    false,
    'nova_structures should be merged into mr_dungeons_andtaverns'
  );
  const dt = result.mods.find((m) => m.id === 'mr_dungeons_andtaverns');
  assert.ok(dt);
  assert.equal(dt.bucket, 'active');
  assert.ok(dt.evidence.some((e) => e.source === 'region_biome_palette'));
  assert.ok(dt.evidence.some((e) => e.source === 'region_structure'));

  assert.equal(result.mods.some((m) => m.id === 'fabric_api_base'), false);
  assert.equal(result.mods.some((m) => m.id === 'fabric_networking_api_v1'), false);
});

test('noise filter rejects synthetic keys and ignored namespaces', () => {
  assert.equal(parseValidResourceLocation('minecraft:stone'), null);
  assert.equal(parseValidResourceLocation('minecraft.mined:dirt'), null);
  assert.equal(parseValidResourceLocation('has_create:root'), null);
  assert.equal(parseValidResourceLocation('https://example.com'), null);
  assert.deepEqual(parseValidResourceLocation('ars_nouveau:amplify_arrow'), {
    namespace: 'ars_nouveau',
    path: 'amplify_arrow',
    full: 'ars_nouveau:amplify_arrow',
  });
});

test('cancellation stops Stage 2 and preserves Stage 1 metadata', async () => {
  const controller = new AbortController();
  let sawPartial = false;
  const result = await runTwoStageSaveScan(createDemoSaveEntries(), {
    signal: controller.signal,
    onPartialResult: (partial) => {
      sawPartial = true;
      assert.ok(partial.mods.length > 0);
      controller.abort();
    },
  });
  assert.equal(sawPartial, true);
  assert.equal(result.metadata.levelName, 'Eldergrove Survival');
  assert.equal(result.metadata.totalChunksScanned, 0);
  assert.ok(result.mods.some((m) => m.id === 'create' && m.bucket === 'active'));
});

test('zip archive ingestion normalizes nested world folder prefix', async () => {
  const entries = createDemoSaveEntries();
  const zipInput: Record<string, Uint8Array> = {};
  for (const e of entries) {
    zipInput[`my_world/${e.path}`] = await e.readBytes();
  }
  const zipped = zipSync(zipInput);
  const result = await runTwoStageSaveScan(entriesFromZipBytes(zipped));
  assert.equal(result.metadata.levelName, 'Eldergrove Survival');
  assert.ok(result.metadata.totalChunksScanned >= 1);
});

test('resolver scoring, environment tagging, and CurseForge proxy fallback', async () => {
  const exactScore = scoreModCandidate({
    queryId: 'create',
    candidateSlug: 'create',
    candidateTitle: 'Create',
    versionAndLoaderConfirmed: true,
    downloads: 10_000_000,
  });
  assert.equal(confidenceFromScore(exactScore), 'exact');
  assert.equal(
    scoreModCandidate({
      queryId: 'farmersdelight',
      candidateSlug: 'buckets-in-dispensers-milk-cows',
      candidateTitle: 'BucketsInDispensersMilkCows',
      versionAndLoaderConfirmed: true,
      downloads: 500_000,
    }),
    0
  );
  assert.equal(
    scoreModCandidate({
      queryId: 'sophisticatedbackpacks',
      candidateSlug: 'evil-seagull',
      candidateTitle: 'Evil Seagull',
      versionAndLoaderConfirmed: true,
      downloads: 50_000,
    }),
    0
  );
  assert.ok(
    scoreModCandidate({
      queryId: 'farmersdelight',
      candidateSlug: 'farmers-delight',
      candidateTitle: "Farmer's Delight",
      versionAndLoaderConfirmed: true,
      downloads: 20_000_000,
    }) >= 0.8
  );
  assert.equal(mapModrinthEnvironment('required', 'unsupported'), 'client');
  assert.equal(mapModrinthEnvironment('required', 'required'), 'both');

  const skipped = await lookupCurseForge('create', '1.21.1', 'neoforge', '');
  assert.equal(skipped.link, null);
  assert.equal(skipped.reachable, false);
});

test('clampMenuPosition keeps context menu inside viewport bounds', () => {
  assert.deepEqual(
    clampMenuPosition(
      { x: 1400, y: 880 },
      { width: 240, height: 180 },
      { width: 1440, height: 900 },
      8
    ),
    { x: 1160, y: 700 }
  );
  assert.deepEqual(
    clampMenuPosition(
      { x: -10, y: 4 },
      { width: 220, height: 120 },
      { width: 1440, height: 900 },
      8
    ),
    { x: 8, y: 8 }
  );
});
