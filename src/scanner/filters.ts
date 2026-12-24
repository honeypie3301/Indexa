export const RESOURCE_LOCATION_RE = /^[a-z][a-z0-9_.-]{1,63}:[a-z0-9_./-]{1,128}$/;

export const IGNORED_NAMESPACES = new Set([
  'minecraft',
  'vanilla',
  'realms',
  'neoforge',
  'forge',
  'fabric',
  'quilt',
  'c',
  'builtin',
  'mod',
  'http',
  'https',
  'file',
  'java',
  'sun',
  'org',
  'com',
  'net',
]);

export const KNOWN_NAMESPACE_ALIASES: Record<string, string> = {
  nova_structures: 'mr_dungeons_andtaverns',
  dungeons_and_taverns: 'mr_dungeons_andtaverns',
  incendium: 'mr_incendium',
  nullscape: 'mr_nullscape',
  terralith: 'mr_terralith',
  structory: 'mr_structory',
  tectonic: 'mr_tectonic',
  geophilic: 'mr_geophilic',
  lithostitched: 'lithostitched',
  ctov: 'mr_choice_theorems_overhauled_village',
  yungsapi: 'yungsapi',
  betterdeserttemples: 'yungsbetterdeserttemples',
  betterdungeons: 'yungsbetterdungeons',
  betterstrongholds: 'yungsbetterstrongholds',
  bettermineshafts: 'yungsbettermineshafts',
  betterfortresses: 'yungsbetterfortresses',
  betterjungletemples: 'yungsbetterjungletemples',
  betteroceanmonuments: 'yungsbetteroceanmonuments',
  betterwitchhuts: 'yungsbetterwitchhuts',
  betterendisland: 'yungsbetterendisland',
  sophisticatedbackpacks: 'sophisticatedbackpacks',
  sophisticatedcore: 'sophisticatedcore',
  curios: 'curios',
  trinkets: 'trinkets',
  jei: 'jei',
  rei: 'roughlyenoughitems',
  emi: 'emi',
  jade: 'jade',
  ae2: 'ae2',
  mekanism: 'mekanism',
  ars_nouveau: 'ars_nouveau',
  create: 'create',
  waystones: 'waystones',
  farmersdelight: 'farmersdelight',
  alexscaves: 'alexscaves',
  alexsmobs: 'alexsmobs',
  citadel: 'citadel',
  xaerominimap: 'xaeros-minimap',
  xaeroworldmap: 'xaeros-world-map',
  journeymap: 'journeymap',
  ftbquests: 'ftbquests',
  ftbchunks: 'ftbchunks',
  ftblibrary: 'ftblibrary',
  sodium: 'sodium',
  iris: 'iris',
  embeddium: 'embeddium',
  oculus: 'oculus',
  distant_horizons: 'distanthorizons',
  distanthorizons: 'distanthorizons',
  exposure: 'exposure',
  securitycraft: 'securitycraft',
  computercraft: 'computercraft',
  compactmachines: 'compactmachines',
  botania: 'botania',
  quark: 'quark',
  supplementaries: 'supplementaries',
  moonlight: 'moonlight',
  towns_and_towers: 'towns-and-towers',
};

export const MODRINTH_SLUG_HINTS: Record<string, string> = {
  farmersdelight: 'farmers-delight',
  sophisticatedbackpacks: 'sophisticated-backpacks',
  sophisticatedcore: 'sophisticated-core',
  alexscaves: 'alexs-caves',
  alexsmobs: 'alexs-mobs',
  mr_dungeons_andtaverns: 'dungeons-and-taverns',
  nova_structures: 'dungeons-and-taverns',
  mr_incendium: 'incendium',
  mr_nullscape: 'nullscape',
  mr_terralith: 'terralith',
  mr_structory: 'structory',
  mr_tectonic: 'tectonic',
  mr_geophilic: 'geophilic',
  mr_choice_theorems_overhauled_village: 'choice-theorems-overhauled-village',
  yungsapi: 'yungs-api',
  yungsbetterdeserttemples: 'yungs-better-desert-temples',
  yungsbetterdungeons: 'yungs-better-dungeons',
  yungsbetterstrongholds: 'yungs-better-strongholds',
  yungsbettermineshafts: 'yungs-better-mineshafts',
  yungsbetterfortresses: 'yungs-better-nether-fortresses',
  yungsbetterjungletemples: 'yungs-better-jungle-temples',
  yungsbetteroceanmonuments: 'yungs-better-ocean-monuments',
  yungsbetterwitchhuts: 'yungs-better-witch-huts',
  yungsbetterendisland: 'yungs-better-end-island',
  roughlyenoughitems: 'rei',
  ars_nouveau: 'ars-nouveau',
  xaerominimap: 'xaeros-minimap',
  xaeroworldmap: 'xaeros-world-map',
  distanthorizons: 'distanthorizons',
  compactmachines: 'compact-machines',
  computercraft: 'cc-tweaked',
  forgified_fabric_api: 'forgified-fabric-api',
  ftbquests: 'ftb-quests',
  ftbchunks: 'ftb-chunks',
  ftblibrary: 'ftb-library',
};

export const CLIENT_ONLY_HINTS = new Set([
  'sodium',
  'iris',
  'embeddium',
  'oculus',
  'indium',
  'rubidium',
  'xaerominimap',
  'xaeros-minimap',
  'xaeroworldmap',
  'xaeros-world-map',
  'journeymap',
  'modmenu',
  'entity_texture_features',
  'entity_model_features',
  'immediatelyfast',
  'entityculling',
  'continuity',
  'dynamic_fps',
  'sound_physics_remastered',
  'presencefootsteps',
  'appleskin',
  'mouse_tweaks',
  'mousetweaks',
  'controlling',
  'searchables',
  'iris_shaders',
  'lambdynamiclights',
  'fresh_animations',
  'distanthorizons',
]);

export const KNOWN_SIBLING_FOLDERS: Array<{ match: RegExp; modId: string }> = [
  { match: /^computercraft(\/|$)/i, modId: 'computercraft' },
  { match: /^betterdeserttemples(\/|$)/i, modId: 'betterdeserttemples' },
  { match: /^exposures(\/|$)/i, modId: 'exposure' },
  { match: /^baritone(\/|$)/i, modId: 'baritone' },
  { match: /^xaeromap\.txt$/i, modId: 'xaeroworldmap' },
  { match: /^journeymap(\/|$)/i, modId: 'journeymap' },
  { match: /^ftbquests(\/|$)/i, modId: 'ftbquests' },
  { match: /^ftbchunks(\/|$)/i, modId: 'ftbchunks' },
  { match: /^ae2(\/|$)/i, modId: 'ae2' },
  { match: /^compactmachines(\/|$)/i, modId: 'compactmachines' },
];

export const SKIPPED_CACHE_PATTERN = /\.(sqlite|sqlite3|db|db-wal|db-shm)$/i;

export function parseValidResourceLocation(raw: string): { namespace: string; path: string; full: string } | null {
  const trimmed = raw.trim();
  if (!trimmed || trimmed.length > 195) return null;

  const lower = trimmed.toLowerCase();
  if (lower.startsWith('http:') || lower.startsWith('https:') || lower.startsWith('file:')) {
    return null;
  }

  if (lower.startsWith('minecraft.')) {
    return null;
  }

  if (!RESOURCE_LOCATION_RE.test(lower)) {
    return null;
  }

  const colonIdx = lower.indexOf(':');
  const namespace = lower.slice(0, colonIdx);
  const path = lower.slice(colonIdx + 1);

  if (IGNORED_NAMESPACES.has(namespace)) {
    return null;
  }

  if (/^has_[a-z0-9_]+$/i.test(namespace)) {
    return null;
  }

  if (namespace.includes('.') && /^(minecraft|java|org|com|net)\./.test(namespace)) {
    return null;
  }

  return { namespace, path, full: lower };
}

export function normalizeModId(id: string): string {
  return id
    .trim()
    .toLowerCase()
    .replace(/^mr_/, '')
    .replace(/_v\d+([._]\d+)*$/, '')
    .replace(/[-_]+/g, '');
}

export function resolveCanonicalAlias(
  namespace: string,
  activeModIds: Set<string>
): string {
  const lower = namespace.toLowerCase();
  if (activeModIds.has(lower)) return lower;

  const mapped = KNOWN_NAMESPACE_ALIASES[lower];
  if (mapped) {
    if (activeModIds.has(mapped)) return mapped;
    const normMapped = normalizeModId(mapped);
    for (const active of activeModIds) {
      if (normalizeModId(active) === normMapped) {
        return active;
      }
    }
    return mapped;
  }

  const normNs = normalizeModId(lower);
  for (const active of activeModIds) {
    if (normalizeModId(active) === normNs) {
      return active;
    }
  }

  return lower;
}

export function shouldCollapseBundledSubmodule(modId: string, allActiveIds: Set<string>): boolean {
  const lower = modId.toLowerCase();
  if (
    lower.startsWith('fabric_') &&
    lower !== 'fabric_api' &&
    (allActiveIds.has('forgified_fabric_api') || allActiveIds.has('fabric_api') || allActiveIds.has('fabric-api'))
  ) {
    return true;
  }
  if (lower.startsWith('c2me_') && lower !== 'c2me' && allActiveIds.has('c2me')) {
    return true;
  }
  return false;
}

export function isLikelyClientOnly(modId: string): boolean {
  const lower = modId.toLowerCase();
  return CLIENT_ONLY_HINTS.has(lower) || CLIENT_ONLY_HINTS.has(normalizeModId(lower));
}
