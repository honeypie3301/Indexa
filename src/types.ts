export type ModBucket =
  | 'active'
  | 'historical_removed'
  | 'required_dependency'
  | 'unresolved';

export type EvidenceSource =
  | 'level_dat_modlist'
  | 'level_dat_datapacks'
  | 'level_dat_worldgen'
  | 'level_dat_gamerules'
  | 'datapacks_folder'
  | 'advancements'
  | 'stats'
  | 'playerdata'
  | 'global_data_dat'
  | 'serverconfig'
  | 'dimension_folder'
  | 'sibling_mod_folder'
  | 'region_block_palette'
  | 'region_biome_palette'
  | 'region_structure'
  | 'region_tick'
  | 'block_entity_container'
  | 'block_entity_component'
  | 'entity_data'
  | 'poi_data';

export interface EvidenceRecord {
  source: EvidenceSource;
  location: string;
  hitCount: number;
  samples: string[];
}

export interface DetectedMod {
  id: string;
  detectedVersion?: string;
  bucket: ModBucket;
  totalHits: number;
  evidence: EvidenceRecord[];
}

export interface ModPlatformLink {
  provider: 'modrinth' | 'curseforge';
  projectId: string;
  slug: string;
  title: string;
  summary: string;
  url: string;
  iconUrl?: string;
  downloads?: number;
  environment: 'client' | 'server' | 'both' | 'unknown';
  matchConfidence: 'exact' | 'high' | 'medium' | 'low';
  requiredDependencies: string[];
}

export interface ResolvedMod extends DetectedMod {
  displayName: string;
  environment: 'client' | 'server' | 'both' | 'unknown';
  modrinth?: ModPlatformLink;
  curseforge?: ModPlatformLink;
}

export interface ScanMetadata {
  levelName: string;
  folderName?: string;
  mcVersion: string;
  dataVersion: number;
  loader: 'neoforge' | 'forge' | 'fabric' | 'quilt' | 'vanilla' | 'sims3' | 'unknown';
  dimensions: string[];
  totalMcaFiles: number;
  totalChunksScanned: number;
  totalBlockEntitiesScanned: number;
  elapsedMs: number;
  skippedBinaryCaches?: string[];
  siblingFolders?: string[];
}

export interface ScanProgressEvent {
  stage:
    | 'idle'
    | 'metadata'
    | 'deep_mca'
    | 'resolving'
    | 'complete'
    | 'cancelled'
    | 'error';
  message: string;
  filesDone: number;
  filesTotal: number;
  chunksScanned: number;
  blockEntitiesScanned: number;
  currentDimension?: string;
  elapsedMs: number;
}

export interface ScanResult {
  metadata: ScanMetadata;
  mods: DetectedMod[];
}

export interface SaveFileEntry {
  path: string;
  size: number;
  readBytes: () => Promise<Uint8Array>;
}
