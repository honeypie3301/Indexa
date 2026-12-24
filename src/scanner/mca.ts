import { gunzipSync, unzlibSync, zlibSync } from 'fflate';
import { asCompound, asList, asString, parseRawNbtCompound, walkNbtStrings } from './nbt';
import type { EvidenceSource } from '../types';

export interface McaHit {
  resourceId: string;
  source: EvidenceSource;
  location: string;
}

export interface McaScanStats {
  chunksScanned: number;
  blockEntitiesScanned: number;
}

export type McaFileGroup = 'region' | 'entities' | 'poi';

const SECTOR_BYTES = 4096;
const HEADER_ENTRIES = 1024;

export function buildMcaArchive(chunks: Uint8Array[]): Uint8Array {
  const header = new Uint8Array(SECTOR_BYTES * 2);
  const view = new DataView(header.buffer);
  const bodies: Uint8Array[] = [];
  let currentSector = 2;

  chunks.forEach((rawChunk, index) => {
    if (index >= HEADER_ENTRIES) return;
    const compressed = zlibSync(rawChunk, { level: 6 });
    const totalLen = compressed.byteLength + 1;
    const paddedSectors = Math.ceil((totalLen + 4) / SECTOR_BYTES);
    const sectorBuf = new Uint8Array(paddedSectors * SECTOR_BYTES);
    const sectorView = new DataView(sectorBuf.buffer);
    sectorView.setUint32(0, totalLen, false);
    sectorBuf[4] = 2;
    sectorBuf.set(compressed, 5);
    bodies.push(sectorBuf);

    const locEntry = ((currentSector & 0xffffff) << 8) | (paddedSectors & 0xff);
    view.setUint32(index * 4, locEntry >>> 0, false);
    currentSector += paddedSectors;
  });

  const out = new Uint8Array(currentSector * SECTOR_BYTES);
  out.set(header, 0);
  let offset = SECTOR_BYTES * 2;
  for (const body of bodies) {
    out.set(body, offset);
    offset += body.byteLength;
  }
  return out;
}

function decompressChunkPayload(bytes: Uint8Array, compressionType: number): Uint8Array | null {
  if (compressionType === 1) {
    return gunzipSync(bytes);
  }
  if (compressionType === 2) {
    return unzlibSync(bytes);
  }
  if (compressionType === 3) {
    return bytes;
  }
  return null;
}

function parseRegionCoords(fileName: string): [number, number] | null {
  const m = fileName.match(/^r\.(-?\d+)\.(-?\d+)\.mca$/i);
  if (!m) return null;
  return [Number.parseInt(m[1], 10), Number.parseInt(m[2], 10)];
}

export function scanMcaBytes(
  bytes: Uint8Array,
  fileName: string,
  group: McaFileGroup,
  onHit: (hit: McaHit) => void,
  shouldAbort?: () => boolean,
  externalChunks?: Map<string, Uint8Array>
): McaScanStats {
  const stats: McaScanStats = { chunksScanned: 0, blockEntitiesScanned: 0 };
  if (bytes.byteLength < SECTOR_BYTES * 2) {
    return stats;
  }

  const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
  const regionCoords = parseRegionCoords(fileName);

  for (let i = 0; i < HEADER_ENTRIES; i += 1) {
    if (shouldAbort?.()) break;

    const entry = view.getUint32(i * 4, false);
    const sectorOffset = entry >>> 8;
    const sectorCount = entry & 0xff;
    if (sectorOffset === 0 || sectorCount === 0) continue;

    const byteStart = sectorOffset * SECTOR_BYTES;
    if (byteStart + 5 > bytes.byteLength) continue;

    const length = view.getUint32(byteStart, false);
    const compFlag = bytes[byteStart + 4];
    const isExternal = (compFlag & 0x80) !== 0;
    const compressionType = compFlag & 0x7f;

    let compressedSlice: Uint8Array | null = null;
    if (isExternal) {
      if (regionCoords && externalChunks) {
        const cx = regionCoords[0] * 32 + (i & 31);
        const cz = regionCoords[1] * 32 + (i >> 5);
        compressedSlice = externalChunks.get(`c.${cx}.${cz}.mcc`) ?? null;
      }
      if (!compressedSlice) continue;
    } else {
      if (length <= 1 || byteStart + 4 + length > bytes.byteLength) continue;
      compressedSlice = bytes.subarray(byteStart + 5, byteStart + 4 + length);
    }

    let decompressed: Uint8Array | null = null;
    try {
      decompressed = decompressChunkPayload(compressedSlice, compressionType);
    } catch {
      continue;
    }
    if (!decompressed) continue;

    let root;
    try {
      root = parseRawNbtCompound(decompressed, { skipNumericArrays: true });
    } catch {
      continue;
    }

    stats.chunksScanned += 1;
    const level = asCompound(root.Level) ?? root;

    if (group === 'region') {
      // Chunk-level mod attachments / capabilities (NeoForge, Forge, Cardinal Components, Fabric)
      for (const attKey of [
        'neoforge:attachments',
        'ForgeCaps',
        'cardinal_components',
        'fabric:attachments',
      ]) {
        const att = asCompound(level[attKey]);
        if (att) {
          walkNbtStrings(att, (text) => {
            onHit({ resourceId: text, source: 'block_entity_component', location: `${attKey} (${fileName})` });
          });
        }
        if (level !== root) {
          const rootAtt = asCompound(root[attKey]);
          if (rootAtt) {
            walkNbtStrings(rootAtt, (text) => {
              onHit({ resourceId: text, source: 'block_entity_component', location: `${attKey} (${fileName})` });
            });
          }
        }
      }

      const sections = asList(level.sections) ?? asList(level.Sections) ?? [];
      for (const secRaw of sections) {
        const sec = asCompound(secRaw);
        if (!sec) continue;

        const blockStates = asCompound(sec.block_states);
        const palette = asList(blockStates?.palette) ?? asList(sec.Palette) ?? [];
        for (const pRaw of palette) {
          const p = asCompound(pRaw);
          const name = asString(p?.Name);
          if (name) {
            onHit({ resourceId: name, source: 'region_block_palette', location: fileName });
          }
        }

        const biomes = asCompound(sec.biomes);
        const biomePalette = asList(biomes?.palette) ?? [];
        for (const bRaw of biomePalette) {
          const biomeName = asString(bRaw);
          if (biomeName) {
            onHit({ resourceId: biomeName, source: 'region_biome_palette', location: fileName });
          }
        }
      }

      const structures = asCompound(level.structures) ?? asCompound(level.Structures);
      if (structures) {
        const starts = asCompound(structures.starts) ?? asCompound(structures.Starts);
        if (starts) {
          for (const key of Object.keys(starts)) {
            onHit({ resourceId: key, source: 'region_structure', location: fileName });
          }
        }
        const refs = asCompound(structures.references) ?? asCompound(structures.References);
        if (refs) {
          for (const key of Object.keys(refs)) {
            onHit({ resourceId: key, source: 'region_structure', location: fileName });
          }
        }
      }

      const blockTicks = asList(level.block_ticks) ?? asList(level.TileTicks) ?? [];
      for (const tickRaw of blockTicks) {
        const tick = asCompound(tickRaw);
        const id = asString(tick?.i);
        if (id) onHit({ resourceId: id, source: 'region_tick', location: fileName });
      }
      const fluidTicks = asList(level.fluid_ticks) ?? asList(level.LiquidTicks) ?? [];
      for (const tickRaw of fluidTicks) {
        const tick = asCompound(tickRaw);
        const id = asString(tick?.i);
        if (id) onHit({ resourceId: id, source: 'region_tick', location: fileName });
      }

      const blockEntities = asList(level.block_entities) ?? asList(level.TileEntities) ?? [];
      for (const beRaw of blockEntities) {
        const be = asCompound(beRaw);
        if (!be) continue;
        stats.blockEntitiesScanned += 1;
        const beId = asString(be.id) ?? 'unknown_block_entity';
        const location = `${beId} (${fileName})`;

        onHit({ resourceId: beId, source: 'block_entity_container', location });
        walkNbtStrings(be, (text, keyPath) => {
          const isComponent =
            keyPath.includes('.components') ||
            keyPath.includes('enchantment') ||
            keyPath.includes('potion') ||
            keyPath.includes('trim') ||
            keyPath.includes('banner') ||
            keyPath.includes('jukebox');
          onHit({
            resourceId: text,
            source: isComponent ? 'block_entity_component' : 'block_entity_container',
            location,
          });
        });
      }
    } else if (group === 'entities') {
      const entities = asList(level.Entities) ?? [];
      for (const entRaw of entities) {
        const ent = asCompound(entRaw);
        if (!ent) continue;
        const entId = asString(ent.id) ?? 'unknown_entity';
        const location = `${entId} (${fileName})`;
        onHit({ resourceId: entId, source: 'entity_data', location });
        walkNbtStrings(ent, (text) => {
          onHit({ resourceId: text, source: 'entity_data', location });
        });
      }
    } else if (group === 'poi') {
      const sections = asCompound(level.Sections) ?? asCompound(level.sections);
      if (sections) {
        for (const secKey of Object.keys(sections)) {
          const sec = asCompound(sections[secKey]);
          const records = asList(sec?.Records) ?? [];
          for (const recRaw of records) {
            const rec = asCompound(recRaw);
            const recType = asString(rec?.type);
            if (recType) {
              onHit({ resourceId: recType, source: 'poi_data', location: fileName });
            }
          }
        }
      }
    }
  }

  return stats;
}
