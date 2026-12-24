use crate::nbt::{parse_nbt, parse_nbt_strings, Tag};
use flate2::read::{GzDecoder, ZlibDecoder};
use rayon::prelude::*;
use serde::Serialize;
use std::collections::{HashMap, HashSet};
use std::fs::{self, File};
use std::io::{BufReader, Cursor as IoCursor, Read, Seek, SeekFrom};
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicUsize, Ordering};
use std::time::{Instant, UNIX_EPOCH};

const MAX_EVIDENCE_PER_MOD: usize = 12;
const MAX_SAMPLES_PER_RECORD: usize = 6;

#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize)]
#[serde(rename_all = "snake_case")]
pub enum ModBucket {
    Active,
    RequiredDependency,
    HistoricalRemoved,
    Unresolved,
}

impl ModBucket {
    pub fn label(self) -> &'static str {
        match self {
            ModBucket::Active => "Active",
            ModBucket::RequiredDependency => "Required Dependency",
            ModBucket::HistoricalRemoved => "Removed Trace",
            ModBucket::Unresolved => "Unresolved",
        }
    }

    pub fn part_label(self) -> &'static str {
        match self {
            ModBucket::Active => "ACTIVE MODS",
            ModBucket::RequiredDependency => "REQUIRED DEPENDENCIES",
            ModBucket::HistoricalRemoved => "HISTORICAL / REMOVED TRACES",
            ModBucket::Unresolved => "UNRESOLVED NAMESPACES",
        }
    }

    pub fn short_label(self) -> &'static str {
        match self {
            ModBucket::Active => "ACTIVE",
            ModBucket::RequiredDependency => "DEP",
            ModBucket::HistoricalRemoved => "REMOVED",
            ModBucket::Unresolved => "UNRESOLVED",
        }
    }
}

#[derive(Debug, Clone, Serialize)]
pub struct EvidenceRecord {
    pub source: String,
    pub location: String,
    pub hit_count: usize,
    pub samples: Vec<String>,
}

#[derive(Debug, Clone, Serialize)]
pub struct DetectedMod {
    pub id: String,
    pub detected_version: Option<String>,
    pub bucket: ModBucket,
    pub is_client_only: bool,
    pub total_hits: usize,
    pub evidence: Vec<EvidenceRecord>,
}

#[derive(Debug, Clone, Serialize)]
pub struct ScanMetadata {
    pub level_name: String,
    pub folder_name: String,
    pub mc_version: String,
    pub data_version: i64,
    pub loader: String,
    pub dimensions: Vec<String>,
    pub total_mca_files: usize,
    pub total_chunks_scanned: usize,
    pub total_block_entities_scanned: usize,
    pub sibling_folders: Vec<String>,
    pub skipped_binary_caches: Vec<String>,
    pub elapsed_ms: u128,
}

#[derive(Debug, Clone)]
pub struct ScanResult {
    pub metadata: ScanMetadata,
    pub mods: Vec<DetectedMod>,
}

#[derive(Debug, Clone)]
pub struct ScanProgress {
    pub stage: String,
    pub message: String,
    pub files_done: usize,
    pub files_total: usize,
    pub chunks_scanned: usize,
    pub elapsed_ms: u128,
}

#[inline]
fn is_ignored_ns(ns: &str) -> bool {
    matches!(
        ns,
        "minecraft"
            | "vanilla"
            | "realms"
            | "neoforge"
            | "forge"
            | "fabric"
            | "quilt"
            | "fml"
            | "c"
            | "builtin"
            | "mod"
            | "file"
            | "http"
            | "https"
            | "java"
            | "sun"
            | "org"
            | "com"
            | "net"
            | "default"
            | "empty"
            | "none"
            | "unknown"
            | "server"
            | "client"
            | "global"
            | "common"
            | "true"
            | "false"
    )
}

#[inline]
fn is_valid_ns(ns: &str) -> bool {
    if ns.len() < 2 || ns.len() > 64 || is_ignored_ns(ns) {
        return false;
    }
    if ns.starts_with("has_") {
        return false;
    }
    if ns.contains('.')
        && (ns.starts_with("minecraft.")
            || ns.starts_with("java.")
            || ns.starts_with("org.")
            || ns.starts_with("com.")
            || ns.starts_with("net."))
    {
        return false;
    }
    let bytes = ns.as_bytes();
    if !bytes[0].is_ascii_lowercase() {
        return false;
    }
    bytes
        .iter()
        .all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || matches!(*b, b'_' | b'-' | b'.'))
}

fn is_client_only_mod(id: &str) -> bool {
    matches!(
        id,
        "iris"
            | "oculus"
            | "sodium"
            | "embeddium"
            | "rubidium"
            | "indium"
            | "lithium_client"
            | "entity_texture_features"
            | "entity_model_features"
            | "distanthorizons"
            | "replaymod"
            | "modmenu"
            | "controlling"
            | "appleskin"
            | "mouse_tweaks"
            | "mousetweaks"
            | "xaerominimap"
            | "xaeroworldmap"
            | "journeymap"
    )
}

fn normalize_mod_id(raw: &str) -> Option<String> {
    let low = raw.trim().to_ascii_lowercase();
    let stripped = low
        .strip_prefix("mod:")
        .or_else(|| low.strip_prefix("mod/"))
        .unwrap_or(&low);
    let ns = stripped.split(':').next()?;
    if is_valid_ns(ns) {
        Some(ns.to_string())
    } else {
        None
    }
}

fn normalize_alias_key(id: &str) -> String {
    let mut s = id.trim().to_ascii_lowercase();
    if let Some(stripped) = s.strip_prefix("mr_") {
        s = stripped.to_string();
    }
    // Strip trailing _v<digits>[._<digits>]*
    if let Some(pos) = s.rfind("_v") {
        let suffix = &s[pos + 2..];
        if !suffix.is_empty()
            && suffix.as_bytes()[0].is_ascii_digit()
            && suffix
                .bytes()
                .all(|b| b.is_ascii_digit() || b == b'.' || b == b'_')
        {
            s.truncate(pos);
        }
    }
    s.replace(['-', '_'], "")
}

fn known_namespace_alias(ns: &str) -> Option<&'static str> {
    match ns {
        "nova_structures" | "dungeons_and_taverns" => Some("mr_dungeons_andtaverns"),
        "incendium" => Some("mr_incendium"),
        "nullscape" => Some("mr_nullscape"),
        "terralith" => Some("mr_terralith"),
        "structory" => Some("mr_structory"),
        "tectonic" => Some("mr_tectonic"),
        "geophilic" => Some("mr_geophilic"),
        "ctov" => Some("mr_choice_theorems_overhauled_village"),
        "betterdeserttemples" => Some("yungsbetterdeserttemples"),
        "betterdungeons" => Some("yungsbetterdungeons"),
        "betterstrongholds" => Some("yungsbetterstrongholds"),
        "bettermineshafts" => Some("yungsbettermineshafts"),
        "betterfortresses" => Some("yungsbetterfortresses"),
        "betterjungletemples" => Some("yungsbetterjungletemples"),
        "betteroceanmonuments" => Some("yungsbetteroceanmonuments"),
        "betterwitchhuts" => Some("yungsbetterwitchhuts"),
        "betterendisland" => Some("yungsbetterendisland"),
        "rei" => Some("roughlyenoughitems"),
        "xaerominimap" => Some("xaeros-minimap"),
        "xaeroworldmap" => Some("xaeros-world-map"),
        "distant_horizons" => Some("distanthorizons"),
        "towns_and_towers" => Some("towns-and-towers"),
        _ => None,
    }
}

fn resolve_canonical_alias(id: &str, active_ids: &HashSet<String>) -> String {
    let low = id.to_ascii_lowercase();
    if active_ids.contains(&low) {
        return low;
    }
    if let Some(mapped) = known_namespace_alias(&low) {
        if active_ids.contains(mapped) {
            return mapped.to_string();
        }
        let norm_mapped = normalize_alias_key(mapped);
        for active in active_ids {
            if normalize_alias_key(active) == norm_mapped {
                return active.clone();
            }
        }
        return mapped.to_string();
    }
    let norm = normalize_alias_key(&low);
    for active in active_ids {
        if normalize_alias_key(active) == norm {
            return active.clone();
        }
    }
    low
}

fn should_collapse_bundled_submodule(mod_id: &str, active_ids: &HashSet<String>) -> bool {
    let low = mod_id.to_ascii_lowercase();
    if low.starts_with("fabric_")
        && low != "fabric_api"
        && (active_ids.contains("forgified_fabric_api")
            || active_ids.contains("fabric_api")
            || active_ids.contains("fabric-api"))
    {
        return true;
    }
    if low.starts_with("c2me_") && low != "c2me" && active_ids.contains("c2me") {
        return true;
    }
    false
}

fn known_sibling_mod_id(rel_low: &str) -> Option<(&'static str, &'static str)> {
    let top = rel_low.split('/').next()?;
    match top {
        "computercraft" => Some(("computercraft", "computercraft")),
        "betterdeserttemples" => Some(("betterdeserttemples", "betterdeserttemples")),
        "exposures" => Some(("exposure", "exposures")),
        "baritone" => Some(("baritone", "baritone")),
        "xaeromap.txt" => Some(("xaeroworldmap", "xaeromap.txt")),
        "journeymap" => Some(("journeymap", "journeymap")),
        "ftbquests" => Some(("ftbquests", "ftbquests")),
        "ftbchunks" => Some(("ftbchunks", "ftbchunks")),
        "ae2" => Some(("ae2", "ae2")),
        "compactmachines" => Some(("compactmachines", "compactmachines")),
        _ => None,
    }
}

fn is_map_dat_file(fname_low: &str) -> bool {
    if let Some(mid) = fname_low.strip_prefix("map_").and_then(|s| s.strip_suffix(".dat")) {
        return !mid.is_empty() && mid.bytes().all(|b| b.is_ascii_digit());
    }
    false
}

fn is_world_data_dat(rel_low: &str, fname_low: &str) -> bool {
    if !fname_low.ends_with(".dat") || fname_low.ends_with("_old.dat") || is_map_dat_file(fname_low) {
        return false;
    }
    if rel_low.starts_with("datapacks/") || rel_low.contains("/datapacks/") {
        return false;
    }
    rel_low.starts_with("data/") || rel_low.contains("/data/")
}

fn parse_region_coords(fname: &str) -> Option<(i32, i32)> {
    let inner = fname.strip_prefix("r.")?.strip_suffix(".mca")?;
    let (rx, rz) = inner.split_once('.')?;
    Some((rx.parse::<i32>().ok()?, rz.parse::<i32>().ok()?))
}

fn scan_datapack_zip_bytes(bytes: &[u8], location: &str, collector: &mut Collector) {
    let cur = IoCursor::new(bytes);
    let Ok(mut z) = zip::ZipArchive::new(cur) else {
        return;
    };
    let mut seen_ns = HashSet::new();
    for i in 0..z.len() {
        let Ok(zf) = z.by_index(i) else {
            continue;
        };
        let name = zf.name().replace('\\', "/");
        if let Some(pos) = name.find("data/") {
            let after = &name[pos + 5..];
            if let Some(ns) = after.split('/').next() {
                if let Some(mod_id) = normalize_mod_id(ns) {
                    if seen_ns.insert(mod_id.clone()) {
                        collector.add(mod_id.clone(), "datapacks/", location, format!("{mod_id}:*"));
                    }
                }
            }
        }
    }
}

fn extract_config_mod_id(rel_low: &str, fname_low: &str) -> Option<String> {
    let in_cfg = rel_low.starts_with("serverconfig/")
        || rel_low.starts_with("defaultconfigs/")
        || rel_low.contains("/serverconfig/")
        || rel_low.contains("/defaultconfigs/");
    if !in_cfg || !fname_low.ends_with(".toml") {
        return None;
    }
    let mut base = fname_low.trim_end_matches(".toml");
    // Strip trailing backup index like -1, -2
    if let Some((head, tail)) = base.rsplit_once('-') {
        if !tail.is_empty() && tail.bytes().all(|b| b.is_ascii_digit()) {
            base = head;
        }
    }
    let id_guess = base
        .trim_end_matches("-server")
        .trim_end_matches("-common")
        .trim_end_matches("-client");
    normalize_mod_id(id_guess)
}

/// Fast zero-allocation pre-filter that returns the lowercase namespace slice & rest when valid.
/// Returns `Some((ns_owned, rest_slice))` only for non-ignored mod namespaces.
#[inline]
fn parse_namespaced(text: &str) -> Option<(String, &str)> {
    let trimmed = text.trim();
    let bytes = trimmed.as_bytes();
    if bytes.len() < 5 || bytes.len() > 140 || !bytes.contains(&b':') {
        return None;
    }
    if bytes.iter().any(|&b| b == b' ' || b == b'\\') {
        return None;
    }
    let (ns, rest) = trimmed.split_once(':')?;
    if ns.len() < 2 || ns.len() > 64 || rest.is_empty() {
        return None;
    }
    // Fast-path: Minecraft IDs are almost always already ASCII lowercase.
    if ns.bytes().all(|b| !b.is_ascii_uppercase()) {
        if !is_valid_ns(ns) {
            return None;
        }
        if !rest
            .bytes()
            .all(|b| b.is_ascii_alphanumeric() || matches!(b, b'_' | b'-' | b'/' | b'.'))
        {
            return None;
        }
        return Some((ns.to_string(), rest));
    }
    let ns_low = ns.to_ascii_lowercase();
    if !is_valid_ns(&ns_low) {
        return None;
    }
    if !rest
        .bytes()
        .all(|b| b.is_ascii_alphanumeric() || matches!(b, b'_' | b'-' | b'/' | b'.'))
    {
        return None;
    }
    Some((ns_low, rest))
}

#[inline]
fn format_sample(ns: &str, rest: &str) -> String {
    if rest.bytes().all(|b| !b.is_ascii_uppercase()) {
        let mut s = String::with_capacity(ns.len() + 1 + rest.len());
        s.push_str(ns);
        s.push(':');
        s.push_str(rest);
        s
    } else {
        format!("{ns}:{}", rest.to_ascii_lowercase())
    }
}

/// Lightweight per-`.mca` collector: zero `location` String and zero inner `HashMap` allocations inside chunk loops.
#[derive(Default)]
struct FileCollector {
    hits: HashMap<String, Vec<(&'static str, usize, Vec<String>)>>,
}

impl FileCollector {
    #[inline]
    fn add_parsed(&mut self, ns: String, rest: &str, source: &'static str) {
        let sample = format_sample(&ns, rest);
        let list = self.hits.entry(ns).or_default();
        if let Some((_, count, samples)) = list.iter_mut().find(|(src, _, _)| *src == source) {
            *count += 1;
            if samples.len() < MAX_SAMPLES_PER_RECORD && !samples.contains(&sample) {
                samples.push(sample);
            }
        } else {
            list.push((source, 1, vec![sample]));
        }
    }

    #[inline]
    fn add_text(&mut self, text: &str, source: &'static str) {
        if let Some((ns, rest)) = parse_namespaced(text) {
            self.add_parsed(ns, rest, source);
        } else if text.contains(':') && text.len() <= 32_768 {
            self.add_embedded(text, source);
        }
    }

    /// Scans embedded JSON / SNBT / command strings (e.g. `give @p modid:sword` or `{"id":"modid:foo"}`).
    fn add_embedded(&mut self, text: &str, source: &'static str) {
        let bytes = text.as_bytes();
        let mut i = 0;
        while i < bytes.len() {
            if bytes[i] == b':' && i >= 2 && i + 1 < bytes.len() {
                // Skip URL schemes like http://, https://, file://
                if bytes[i + 1] == b'/' && i + 2 < bytes.len() && bytes[i + 2] == b'/' {
                    i += 3;
                    continue;
                }
                let mut start = i;
                while start > 0 {
                    let b = bytes[start - 1];
                    if b.is_ascii_lowercase()
                        || b.is_ascii_digit()
                        || matches!(b, b'_' | b'-' | b'.')
                    {
                        start -= 1;
                    } else {
                        break;
                    }
                }
                let mut end = i + 1;
                while end < bytes.len() {
                    let b = bytes[end];
                    if b.is_ascii_lowercase()
                        || b.is_ascii_digit()
                        || matches!(b, b'_' | b'-' | b'/' | b'.')
                    {
                        end += 1;
                    } else {
                        break;
                    }
                }
                if start < i && end > i + 1 {
                    let ns_len = i - start;
                    let rest_len = end - (i + 1);
                    if (2..=64).contains(&ns_len) && rest_len <= 128 {
                        if let (Ok(ns), Ok(rest)) = (
                            std::str::from_utf8(&bytes[start..i]),
                            std::str::from_utf8(&bytes[i + 1..end]),
                        ) {
                            if is_valid_ns(ns) {
                                self.add_parsed(ns.to_string(), rest, source);
                            }
                        }
                    }
                }
                i = end;
                continue;
            }
            i += 1;
        }
    }
}

/// Bounded-memory collector: tracks exact `total_hits` per mod while retaining only top `MAX_EVIDENCE_PER_MOD` records.
#[derive(Default)]
struct Collector {
    versions: HashMap<String, String>,
    active_ids: HashSet<String>,
    total_hits: HashMap<String, usize>,
    evidence: HashMap<String, Vec<EvidenceRecord>>,
}

impl Collector {
    fn add_record(&mut self, mod_id: String, rec: EvidenceRecord) {
        *self.total_hits.entry(mod_id.clone()).or_insert(0) += rec.hit_count;
        let list = self.evidence.entry(mod_id).or_default();
        if let Some(existing) = list
            .iter_mut()
            .find(|e| e.source == rec.source && e.location == rec.location)
        {
            existing.hit_count += rec.hit_count;
            for s in rec.samples {
                if existing.samples.len() < MAX_SAMPLES_PER_RECORD && !existing.samples.contains(&s)
                {
                    existing.samples.push(s);
                }
            }
        } else {
            list.push(rec);
        }
        Self::prune(list);
    }

    fn add(&mut self, mod_id: String, source: &'static str, location: &str, sample: String) {
        self.add_record(
            mod_id,
            EvidenceRecord {
                source: source.to_string(),
                location: location.to_string(),
                hit_count: 1,
                samples: vec![sample],
            },
        );
    }

    fn merge_file(&mut self, file: FileCollector, location: &str) {
        for (mod_id, sources) in file.hits {
            for (source, hits, samples) in sources {
                self.add_record(
                    mod_id.clone(),
                    EvidenceRecord {
                        source: source.to_string(),
                        location: location.to_string(),
                        hit_count: hits,
                        samples,
                    },
                );
            }
        }
    }

    fn merge(&mut self, other: Collector) {
        for (k, v) in other.versions {
            self.versions.entry(k).or_insert(v);
        }
        self.active_ids.extend(other.active_ids);
        for (k, h) in other.total_hits {
            *self.total_hits.entry(k).or_insert(0) += h;
        }
        for (mod_id, other_list) in other.evidence {
            let list = self.evidence.entry(mod_id).or_default();
            for rec in other_list {
                if let Some(existing) = list
                    .iter_mut()
                    .find(|e| e.source == rec.source && e.location == rec.location)
                {
                    existing.hit_count += rec.hit_count;
                    for s in rec.samples {
                        if existing.samples.len() < MAX_SAMPLES_PER_RECORD
                            && !existing.samples.contains(&s)
                        {
                            existing.samples.push(s);
                        }
                    }
                } else {
                    list.push(rec);
                }
            }
            Self::prune(list);
        }
    }

    #[inline]
    fn prune(list: &mut Vec<EvidenceRecord>) {
        if list.len() > MAX_EVIDENCE_PER_MOD * 2 {
            list.sort_by(|a, b| b.hit_count.cmp(&a.hit_count));
            list.truncate(MAX_EVIDENCE_PER_MOD);
        }
    }
}

fn collect_nbt_hits_file(tag: &Tag, source: &'static str, out: &mut FileCollector) {
    match tag {
        Tag::String(s) => out.add_text(s, source),
        Tag::List(items) => {
            for item in items {
                collect_nbt_hits_file(item, source, out);
            }
        }
        Tag::Compound(map) => {
            for (k, v) in map {
                out.add_text(k, source);
                collect_nbt_hits_file(v, source, out);
            }
        }
        _ => {}
    }
}

fn collect_nbt_hits(tag: &Tag, source: &'static str, location: &str, out: &mut Collector) {
    let mut fc = FileCollector::default();
    collect_nbt_hits_file(tag, source, &mut fc);
    out.merge_file(fc, location);
}

fn parse_level_dat(bytes: &[u8], collector: &mut Collector, meta: &mut ScanMetadata) {
    let mut raw = Vec::new();
    let decoded = if bytes.starts_with(&[0x1f, 0x8b]) {
        GzDecoder::new(bytes).read_to_end(&mut raw).ok().map(|_| raw.as_slice())
    } else {
        Some(bytes)
    };
    let Some(nbt_bytes) = decoded else {
        return;
    };
    let Some(root) = parse_nbt(nbt_bytes) else {
        return;
    };

    if let Some(data) = root.get("Data") {
        if let Some(name) = data.get("LevelName").and_then(Tag::as_str) {
            meta.level_name = name.to_string();
        }
        if let Some(dv) = data.get("DataVersion").and_then(Tag::as_i64) {
            meta.data_version = dv;
        }
        if let Some(ver) = data.get("Version").and_then(|v| v.get("Name")).and_then(Tag::as_str) {
            meta.mc_version = ver.to_string();
        }
        if let Some(brands) = data.get("ServerBrands").and_then(Tag::as_list) {
            for b in brands {
                if let Some(s) = b.as_str() {
                    let low = s.to_ascii_lowercase();
                    if low.contains("neoforge") {
                        meta.loader = "neoforge".into();
                    } else if low.contains("forge") {
                        meta.loader = "forge".into();
                    } else if low.contains("quilt") {
                        meta.loader = "quilt".into();
                    } else if low.contains("fabric") {
                        meta.loader = "fabric".into();
                    } else if low.contains("vanilla") && meta.loader == "unknown" {
                        meta.loader = "vanilla".into();
                    }
                }
            }
        }
        if let Some(dp) = data.get("DataPacks") {
            if let Some(packs) = dp.get("Enabled").and_then(Tag::as_list) {
                for p in packs {
                    if let Some(s) = p.as_str() {
                        if let Some(id) = normalize_mod_id(s) {
                            collector.active_ids.insert(id.clone());
                            collector.add(id, "level.dat datapacks", "level.dat (DataPacks)", s.to_string());
                        }
                    }
                }
            }
            if let Some(packs) = dp.get("Disabled").and_then(Tag::as_list) {
                for p in packs {
                    if let Some(s) = p.as_str() {
                        let low = s.to_ascii_lowercase();
                        if low.starts_with("mod:") || low.starts_with("mod/") {
                            if let Some(id) = normalize_mod_id(s) {
                                collector.add(
                                    id,
                                    "level.dat datapacks (disabled)",
                                    "level.dat (DataPacks.Disabled)",
                                    s.to_string(),
                                );
                            }
                        }
                    }
                }
            }
        }
        if let Some(wgs) = data.get("WorldGenSettings") {
            collect_nbt_hits(wgs, "level.dat worldgen", "level.dat (WorldGenSettings)", collector);
            if let Some(dims) = wgs.get("dimensions").and_then(Tag::as_compound) {
                for dim_key in dims.keys() {
                    if !meta.dimensions.contains(dim_key) {
                        meta.dimensions.push(dim_key.clone());
                    }
                }
            }
        }
        if let Some(rules) = data.get("GameRules").and_then(Tag::as_compound) {
            for k in rules.keys() {
                if let Some((ns, rest)) = parse_namespaced(k) {
                    let sample = format_sample(&ns, rest);
                    collector.add(ns, "level.dat gamerules", "level.dat (GameRules)", sample);
                }
            }
        }
    }

    let fml_tag = root
        .get("fml")
        .or_else(|| root.get("FML"))
        .or_else(|| {
            root.get("Data")
                .and_then(|d| d.get("fml").or_else(|| d.get("FML")))
        });
    if let Some(fml) = fml_tag {
        if let Some(list) = fml
            .get("LoadingModList")
            .or_else(|| fml.get("ModList"))
            .and_then(Tag::as_list)
        {
            if !list.is_empty() && (meta.loader == "unknown" || meta.loader == "vanilla") {
                meta.loader = "forge".into();
            }
            for item in list {
                let id = item
                    .get("ModId")
                    .or_else(|| item.get("modId"))
                    .and_then(Tag::as_str);
                let ver = item
                    .get("ModVersion")
                    .or_else(|| item.get("modVersion"))
                    .and_then(Tag::as_str);
                if let Some(raw_id) = id {
                    if let Some(mod_id) = normalize_mod_id(raw_id) {
                        let sample = match ver {
                            Some(v) if !v.is_empty() => {
                                collector.versions.insert(mod_id.clone(), v.to_string());
                                format!("{mod_id}@{v}")
                            }
                            _ => mod_id.clone(),
                        };
                        collector.active_ids.insert(mod_id.clone());
                        collector.add(mod_id, "level.dat mod list", "level.dat (fml.LoadingModList)", sample);
                    }
                }
            }
        }
        // Older Forge 1.13-1.19 saves record every registered block/item/entity/biome/fluid in fml.Registries.
        if let Some(registries) = fml.get("Registries").and_then(Tag::as_compound) {
            for reg_val in registries.values() {
                for list_key in ["ids", "aliases"] {
                    if let Some(entries) = reg_val.get(list_key).and_then(Tag::as_list) {
                        for entry in entries {
                            if let Some(k) = entry.get("K").and_then(Tag::as_str) {
                                if let Some((ns, rest)) = parse_namespaced(k) {
                                    let sample = format_sample(&ns, rest);
                                    collector.add(
                                        ns,
                                        "level.dat registries",
                                        "level.dat (fml.Registries)",
                                        sample,
                                    );
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

fn scan_json_keys(text: &str, source: &'static str, location: &str, out: &mut Collector) {
    let mut fc = FileCollector::default();
    let bytes = text.as_bytes();
    let mut i = 0;
    while i < bytes.len() {
        if bytes[i] == b'"' {
            let start = i + 1;
            i += 1;
            while i < bytes.len() && bytes[i] != b'"' {
                if bytes[i] == b'\\' {
                    i += 1;
                }
                i += 1;
            }
            if i <= bytes.len() && start < i {
                if let Ok(s) = std::str::from_utf8(&bytes[start..i]) {
                    fc.add_text(s, source);
                }
            }
        }
        i += 1;
    }
    out.merge_file(fc, location);
}

/// Minimal zero-dependency decoder for Minecraft 1.20.5+ LZ4BlockInputStream (compression type 4).
fn decode_lz4_block_stream(data: &[u8], out: &mut Vec<u8>) -> bool {
    const MAGIC: &[u8; 8] = b"LZ4Block";
    let mut pos = 0;
    while pos < data.len() {
        if pos + 21 > data.len() || &data[pos..pos + 8] != MAGIC {
            return false;
        }
        let token = data[pos + 8];
        let method = token & 0xf0;
        let comp_len = u32::from_le_bytes([
            data[pos + 9],
            data[pos + 10],
            data[pos + 11],
            data[pos + 12],
        ]) as usize;
        let decomp_len = u32::from_le_bytes([
            data[pos + 13],
            data[pos + 14],
            data[pos + 15],
            data[pos + 16],
        ]) as usize;
        pos += 21; // skip magic(8) + token(1) + comp_len(4) + decomp_len(4) + checksum(4)
        if comp_len == 0 && decomp_len == 0 {
            return true; // end-of-stream block
        }
        if pos + comp_len > data.len() || decomp_len > 32 * 1024 * 1024 {
            return false;
        }
        let src = &data[pos..pos + comp_len];
        pos += comp_len;
        if method == 0x10 {
            if src.len() != decomp_len {
                return false;
            }
            out.extend_from_slice(src);
        } else if method == 0x20 {
            let block_start = out.len();
            let mut sp = 0;
            while sp < src.len() {
                let b = src[sp];
                sp += 1;
                let mut lit_len = (b >> 4) as usize;
                if lit_len == 15 {
                    loop {
                        if sp >= src.len() {
                            return false;
                        }
                        let add = src[sp] as usize;
                        sp += 1;
                        lit_len += add;
                        if add != 255 {
                            break;
                        }
                    }
                }
                if sp + lit_len > src.len() {
                    return false;
                }
                out.extend_from_slice(&src[sp..sp + lit_len]);
                sp += lit_len;
                if sp >= src.len() {
                    break;
                }
                if sp + 2 > src.len() {
                    return false;
                }
                let offset = u16::from_le_bytes([src[sp], src[sp + 1]]) as usize;
                sp += 2;
                if offset == 0 || offset > out.len() - block_start {
                    return false;
                }
                let mut match_len = (b & 0x0f) as usize;
                if match_len == 15 {
                    loop {
                        if sp >= src.len() {
                            return false;
                        }
                        let add = src[sp] as usize;
                        sp += 1;
                        match_len += add;
                        if add != 255 {
                            break;
                        }
                    }
                }
                match_len += 4;
                for _ in 0..match_len {
                    let idx = out.len() - offset;
                    let byte = out[idx];
                    out.push(byte);
                }
            }
            if out.len() - block_start != decomp_len {
                return false;
            }
        } else {
            return false;
        }
    }
    !out.is_empty()
}

fn decode_chunk_payload(comp_type: u8, data: &[u8], out: &mut Vec<u8>) -> bool {
    out.clear();
    match comp_type {
        1 => GzDecoder::new(data).read_to_end(out).is_ok(),
        2 => ZlibDecoder::new(data).read_to_end(out).is_ok(),
        3 => {
            out.extend_from_slice(data);
            true
        }
        4 => decode_lz4_block_stream(data, out),
        _ => false,
    }
}

fn scan_mca_reader<R: Read + Seek>(
    reader: &mut R,
    region_coords: Option<(i32, i32)>,
    read_external: Option<&dyn Fn(i32, i32) -> Option<Vec<u8>>>,
    chunks_counter: &AtomicUsize,
    be_counter: &AtomicUsize,
) -> FileCollector {
    let mut out = FileCollector::default();
    let mut header = [0u8; 4096];
    if reader.read_exact(&mut header).is_err() {
        return out;
    }

    // Sort active chunk entries by sector_offset ascending for sequential disk reads.
    let mut offsets: Vec<(u64, usize)> = Vec::with_capacity(256);
    for i in 0..1024 {
        let entry = u32::from_be_bytes([
            header[i * 4],
            header[i * 4 + 1],
            header[i * 4 + 2],
            header[i * 4 + 3],
        ]);
        let sector_offset = (entry >> 8) as u64;
        let sector_count = entry & 0xff;
        if sector_offset != 0 && sector_count != 0 {
            offsets.push((sector_offset * 4096, i));
        }
    }
    offsets.sort_unstable_by_key(|&(off, _)| off);

    let mut comp_buf = Vec::with_capacity(16 * 1024);
    let mut raw_buf = Vec::with_capacity(64 * 1024);
    let mut len_hdr = [0u8; 5];
    let mut local_chunks = 0usize;
    let mut local_bes = 0usize;

    for (byte_offset, chunk_idx) in offsets {
        if reader.seek(SeekFrom::Start(byte_offset)).is_err() {
            continue;
        }
        if reader.read_exact(&mut len_hdr).is_err() {
            continue;
        }
        let len = u32::from_be_bytes([len_hdr[0], len_hdr[1], len_hdr[2], len_hdr[3]]) as usize;
        let comp_flag = len_hdr[4];
        let is_external = (comp_flag & 0x80) != 0;
        let comp_type = comp_flag & 0x7f;

        let ok = if is_external {
            if let (Some((rx, rz)), Some(fetcher)) = (region_coords, read_external) {
                let cx = rx * 32 + (chunk_idx as i32 & 31);
                let cz = rz * 32 + (chunk_idx as i32 >> 5);
                if let Some(ext_bytes) = fetcher(cx, cz) {
                    decode_chunk_payload(comp_type, &ext_bytes, &mut raw_buf)
                } else {
                    false
                }
            } else {
                false
            }
        } else {
            if len <= 1 || len > 16 * 1024 * 1024 {
                continue;
            }
            comp_buf.resize(len - 1, 0);
            if reader.read_exact(&mut comp_buf).is_err() {
                continue;
            }
            decode_chunk_payload(comp_type, &comp_buf, &mut raw_buf)
        };
        if !ok {
            continue;
        }
        local_chunks += 1;
        if let Some(root) = parse_nbt_strings(&raw_buf) {
            // 1.13-1.17 Anvil chunks wrap chunk data inside `Level`; 1.18+ places fields at root.
            let level = root.get("Level").unwrap_or(&root);
            // Chunk-level mod attachments / capabilities (NeoForge, Forge, Cardinal Components, Fabric)
            for att_key in [
                "neoforge:attachments",
                "ForgeCaps",
                "cardinal_components",
                "fabric:attachments",
            ] {
                if let Some(att) = level.get(att_key) {
                    collect_nbt_hits_file(att, "chunk attachments", &mut out);
                }
                if root.get("Level").is_some() {
                    if let Some(att) = root.get(att_key) {
                        collect_nbt_hits_file(att, "chunk attachments", &mut out);
                    }
                }
            }
            if let Some(bes) = level
                .get("block_entities")
                .or_else(|| level.get("TileEntities"))
                .and_then(Tag::as_list)
            {
                local_bes += bes.len();
                for be in bes {
                    collect_nbt_hits_file(be, "container NBT", &mut out);
                }
            }
            if let Some(sections) = level
                .get("sections")
                .or_else(|| level.get("Sections"))
                .and_then(Tag::as_list)
            {
                for sec in sections {
                    if let Some(pal) = sec
                        .get("block_states")
                        .and_then(|b| b.get("palette"))
                        .or_else(|| sec.get("Palette"))
                        .and_then(Tag::as_list)
                    {
                        for p in pal {
                            if let Some(name) = p.get("Name").and_then(Tag::as_str) {
                                out.add_text(name, "block palette");
                            }
                        }
                    }
                    if let Some(bpal) = sec
                        .get("biomes")
                        .and_then(|b| b.get("palette"))
                        .and_then(Tag::as_list)
                    {
                        for p in bpal {
                            if let Some(name) = p.as_str() {
                                out.add_text(name, "biome palette");
                            }
                        }
                    }
                }
            } else if let Some(poi_secs) = level
                .get("Sections")
                .or_else(|| level.get("sections"))
                .and_then(Tag::as_compound)
            {
                for sec in poi_secs.values() {
                    if let Some(records) = sec.get("Records").and_then(Tag::as_list) {
                        for rec in records {
                            if let Some(t) = rec.get("type").and_then(Tag::as_str) {
                                out.add_text(t, "poi/");
                            }
                        }
                    }
                }
            }
            if let Some(ents) = level.get("Entities").and_then(Tag::as_list) {
                for e in ents {
                    collect_nbt_hits_file(e, "entities/", &mut out);
                }
            }
            if let Some(structures) = level
                .get("structures")
                .or_else(|| level.get("Structures"))
            {
                if let Some(starts) = structures
                    .get("starts")
                    .or_else(|| structures.get("Starts"))
                {
                    collect_nbt_hits_file(starts, "structures", &mut out);
                }
                if let Some(refs) = structures
                    .get("references")
                    .or_else(|| structures.get("References"))
                {
                    collect_nbt_hits_file(refs, "structures", &mut out);
                }
            }
            for tick_key in ["block_ticks", "TileTicks", "fluid_ticks", "LiquidTicks"] {
                if let Some(ticks) = level.get(tick_key).and_then(Tag::as_list) {
                    for t in ticks {
                        if let Some(id) = t.get("i").and_then(Tag::as_str) {
                            out.add_text(id, "scheduled ticks");
                        }
                    }
                }
            }
        }
    }
    if local_chunks > 0 {
        chunks_counter.fetch_add(local_chunks, Ordering::Relaxed);
    }
    if local_bes > 0 {
        be_counter.fetch_add(local_bes, Ordering::Relaxed);
    }
    out
}

fn collect_files(dir: &Path, out: &mut Vec<PathBuf>) {
    let Ok(entries) = fs::read_dir(dir) else {
        return;
    };
    for entry in entries.flatten() {
        let path = entry.path();
        let name = entry.file_name().to_string_lossy().to_string();
        if path.is_dir() {
            if matches!(name.as_str(), "logs" | "crash-reports" | "backups" | "screenshots") {
                continue;
            }
            collect_files(&path, out);
        } else if path.is_file() {
            out.push(path);
        }
    }
}

fn finalize_result(collector: Collector, mut meta: ScanMetadata, started: Instant) -> ScanResult {
    meta.elapsed_ms = started.elapsed().as_millis();
    meta.dimensions.sort();
    meta.dimensions.dedup();
    if meta.dimensions.is_empty() {
        meta.dimensions.push("minecraft:overworld".into());
    }
    meta.sibling_folders.sort();
    meta.sibling_folders.dedup();
    meta.skipped_binary_caches.sort();
    meta.skipped_binary_caches.dedup();

    let has_active_list = !collector.active_ids.is_empty();
    let active_ids = collector.active_ids;

    // Merge namespace aliases (e.g. nova_structures -> mr_dungeons_andtaverns) after active_ids is complete
    // and collapse bundled sub-modules (fabric_* / c2me_*).
    let mut merged_hits: HashMap<String, usize> = HashMap::new();
    let mut merged_versions: HashMap<String, String> = collector.versions;
    let mut merged_evidence: HashMap<String, Vec<EvidenceRecord>> = HashMap::new();

    for (raw_id, ev_list) in collector.evidence {
        let canonical = resolve_canonical_alias(&raw_id, &active_ids);
        if should_collapse_bundled_submodule(&canonical, &active_ids) {
            continue;
        }
        let raw_total = collector
            .total_hits
            .get(&raw_id)
            .copied()
            .unwrap_or_else(|| ev_list.iter().map(|e| e.hit_count).sum());
        *merged_hits.entry(canonical.clone()).or_insert(0) += raw_total;
        if !merged_versions.contains_key(&canonical) {
            if let Some(v) = merged_versions.get(&raw_id).cloned() {
                merged_versions.insert(canonical.clone(), v);
            }
        }
        let target = merged_evidence.entry(canonical).or_default();
        for rec in ev_list {
            if let Some(existing) = target
                .iter_mut()
                .find(|e| e.source == rec.source && e.location == rec.location)
            {
                existing.hit_count += rec.hit_count;
                for s in rec.samples {
                    if existing.samples.len() < MAX_SAMPLES_PER_RECORD
                        && !existing.samples.contains(&s)
                    {
                        existing.samples.push(s);
                    }
                }
            } else {
                target.push(rec);
            }
        }
    }

    let mut mods: Vec<DetectedMod> = merged_evidence
        .into_iter()
        .map(|(id, mut evidence)| {
            evidence.sort_by(|a, b| b.hit_count.cmp(&a.hit_count));
            evidence.truncate(MAX_EVIDENCE_PER_MOD);
            evidence.shrink_to_fit();
            let total_hits = merged_hits
                .get(&id)
                .copied()
                .unwrap_or_else(|| evidence.iter().map(|e| e.hit_count).sum());
            let bucket = if has_active_list {
                if active_ids.contains(&id) {
                    ModBucket::Active
                } else {
                    ModBucket::HistoricalRemoved
                }
            } else {
                ModBucket::Active
            };
            DetectedMod {
                detected_version: merged_versions.get(&id).cloned(),
                is_client_only: is_client_only_mod(&id),
                id,
                bucket,
                total_hits,
                evidence,
            }
        })
        .collect();
    mods.sort_by(|a, b| {
        a.bucket
            .cmp(&b.bucket)
            .then_with(|| b.total_hits.cmp(&a.total_hits))
            .then_with(|| a.id.cmp(&b.id))
    });
    mods.shrink_to_fit();
    meta.dimensions.shrink_to_fit();
    meta.sibling_folders.shrink_to_fit();
    meta.skipped_binary_caches.shrink_to_fit();
    ScanResult { metadata: meta, mods }
}

pub fn scan_path(
    path: &Path,
    on_progress: &(dyn Fn(ScanProgress) + Sync),
) -> Result<ScanResult, String> {
    if path.is_file() {
        let is_zip = path
            .extension()
            .and_then(|e| e.to_str())
            .map(|e| e.eq_ignore_ascii_case("zip"))
            .unwrap_or(false);
        if is_zip {
            return scan_zip(path, on_progress);
        }
        return Err("Selected file is not a .zip archive.".into());
    }
    if !path.is_dir() {
        return Err("Selected path does not exist.".into());
    }

    let started = Instant::now();
    let mut files = Vec::new();
    collect_files(path, &mut files);

    let folder_name = path
        .file_name()
        .and_then(|s| s.to_str())
        .unwrap_or("")
        .to_string();

    let mut meta = ScanMetadata {
        level_name: if folder_name.is_empty() {
            "Minecraft World".into()
        } else {
            folder_name.clone()
        },
        folder_name,
        mc_version: "Unknown".into(),
        data_version: 0,
        loader: "unknown".into(),
        dimensions: Vec::new(),
        total_mca_files: 0,
        total_chunks_scanned: 0,
        total_block_entities_scanned: 0,
        sibling_folders: Vec::new(),
        skipped_binary_caches: Vec::new(),
        elapsed_ms: 0,
    };

    if let Ok(entries) = fs::read_dir(path) {
        for entry in entries.flatten() {
            let name = entry.file_name().to_string_lossy().to_string();
            let low = name.to_ascii_lowercase();
            if entry.path().is_dir()
                && !matches!(
                    low.as_str(),
                    "advancements"
                        | "data"
                        | "datapacks"
                        | "dimensions"
                        | "dim-1"
                        | "dim1"
                        | "entities"
                        | "playerdata"
                        | "poi"
                        | "region"
                        | "serverconfig"
                        | "stats"
                )
            {
                meta.sibling_folders.push(name);
            }
        }
    }

    let mut collector = Collector::default();
    let mut mca_files = Vec::new();
    let total_files = files.len();

    on_progress(ScanProgress {
        stage: "metadata".into(),
        message: "Reading level.dat, data/*.dat, and JSON metadata...".into(),
        files_done: 0,
        files_total: total_files,
        chunks_scanned: 0,
        elapsed_ms: started.elapsed().as_millis(),
    });

    for fp in &files {
        let rel = fp
            .strip_prefix(path)
            .unwrap_or(fp)
            .to_string_lossy()
            .replace('\\', "/");
        let low = rel.to_ascii_lowercase();
        let fname = fp.file_name().and_then(|s| s.to_str()).unwrap_or("");
        if low.ends_with(".sqlite") || low.ends_with(".sqlite-wal") || low.ends_with(".sqlite-shm") {
            meta.skipped_binary_caches.push(fname.to_string());
            continue;
        }
        if let Some((mod_id, label)) = known_sibling_mod_id(&low) {
            collector.add(mod_id.to_string(), "sibling folder", label, rel.clone());
        }
        if let Some(after) = low.strip_prefix("dimensions/") {
            let mut parts = after.split('/');
            if let (Some(ns), Some(dim)) = (parts.next(), parts.next()) {
                if !ns.is_empty() && !dim.is_empty() {
                    let dim_id = format!("{ns}:{dim}");
                    if !meta.dimensions.contains(&dim_id) {
                        meta.dimensions.push(dim_id.clone());
                    }
                    if let Some(mod_id) = normalize_mod_id(ns) {
                        collector.add(mod_id, "dimensions/", &format!("dimensions/{ns}/{dim}/"), dim_id);
                    }
                }
            }
        }
        if low == "level.dat" {
            if let Ok(bytes) = fs::read(fp) {
                parse_level_dat(&bytes, &mut collector, &mut meta);
            }
        } else if low.ends_with(".mca") {
            mca_files.push((fp.clone(), rel));
        } else if is_world_data_dat(&low, &fname.to_ascii_lowercase())
            || (low.ends_with(".dat") && !low.ends_with("_old.dat") && low.starts_with("playerdata/"))
        {
            if let Ok(bytes) = fs::read(fp) {
                let mut raw = Vec::new();
                let nbt_bytes = if bytes.starts_with(&[0x1f, 0x8b]) {
                    GzDecoder::new(&bytes[..]).read_to_end(&mut raw).ok().map(|_| raw.as_slice())
                } else {
                    Some(bytes.as_slice())
                };
                if let Some(nb) = nbt_bytes {
                    if let Some(tag) = parse_nbt_strings(nb) {
                        let src = if low.starts_with("playerdata/") {
                            "playerdata/"
                        } else {
                            "data/*.dat"
                        };
                        collect_nbt_hits(&tag, src, &rel, &mut collector);
                    }
                }
            }
        } else if low.ends_with(".json") && (low.starts_with("advancements/") || low.starts_with("stats/")) {
            if let Ok(text) = fs::read_to_string(fp) {
                let src = if low.starts_with("advancements/") {
                    "advancements/"
                } else {
                    "stats/"
                };
                scan_json_keys(&text, src, &rel, &mut collector);
            }
        } else if low.starts_with("datapacks/") {
            if low.ends_with(".zip") {
                if let Ok(bytes) = fs::read(fp) {
                    scan_datapack_zip_bytes(&bytes, &rel, &mut collector);
                }
            } else if let Some(pos) = low.find("/data/") {
                if let Some(ns) = low[pos + 6..].split('/').next() {
                    if let Some(mod_id) = normalize_mod_id(ns) {
                        collector.add(mod_id, "datapacks/", &rel, rel.clone());
                    }
                }
            }
        } else if let Some(mod_id) = extract_config_mod_id(&low, &fname.to_ascii_lowercase()) {
            collector.add(mod_id.clone(), "serverconfig/", &rel, mod_id);
        } else if known_sibling_mod_id(&low).is_some() {
            let fname_low = fname.to_ascii_lowercase();
            if fname_low.ends_with(".nbt") {
                if let Ok(bytes) = fs::read(fp) {
                    let mut raw = Vec::new();
                    let nbt_bytes = if bytes.starts_with(&[0x1f, 0x8b]) {
                        GzDecoder::new(&bytes[..])
                            .read_to_end(&mut raw)
                            .ok()
                            .map(|_| raw.as_slice())
                    } else {
                        Some(bytes.as_slice())
                    };
                    if let Some(nb) = nbt_bytes {
                        if let Some(tag) = parse_nbt_strings(nb) {
                            collect_nbt_hits(&tag, "mod folder NBT", &rel, &mut collector);
                        }
                    }
                }
            } else if matches!(
                Path::new(&fname_low).extension().and_then(|e| e.to_str()),
                Some("snbt" | "json" | "toml" | "lua")
            ) {
                if let Ok(meta_f) = fs::metadata(fp) {
                    if meta_f.len() <= 4 * 1024 * 1024 {
                        if let Ok(text) = fs::read_to_string(fp) {
                            let mut fc = FileCollector::default();
                            fc.add_embedded(&text, "mod folder data");
                            collector.merge_file(fc, &rel);
                        }
                    }
                }
            }
        }
    }
    drop(files);

    meta.total_mca_files = mca_files.len();
    let chunks_counter = AtomicUsize::new(0);
    let be_counter = AtomicUsize::new(0);
    let done_counter = AtomicUsize::new(0);
    let mca_total = mca_files.len();

    // Scoped thread pool is dropped right after scan so worker stacks & per-thread heap pages are reclaimed immediately.
    let threads = std::thread::available_parallelism()
        .map(|n| n.get())
        .unwrap_or(4)
        .clamp(2, 6);
    let merged_mca = if let Ok(pool) = rayon::ThreadPoolBuilder::new().num_threads(threads).build() {
        pool.install(|| {
            mca_files
                .par_iter()
                .fold(Collector::default, |mut acc, (fp, rel)| {
                    if let Ok(file) = File::open(fp) {
                        let mut reader = BufReader::with_capacity(64 * 1024, file);
                        let coords = fp
                            .file_name()
                            .and_then(|s| s.to_str())
                            .and_then(parse_region_coords);
                        let parent = fp.parent();
                        let ext_fetcher = |cx: i32, cz: i32| -> Option<Vec<u8>> {
                            let dir = parent?;
                            fs::read(dir.join(format!("c.{cx}.{cz}.mcc"))).ok()
                        };
                        let fc = scan_mca_reader(
                            &mut reader,
                            coords,
                            Some(&ext_fetcher),
                            &chunks_counter,
                            &be_counter,
                        );
                        acc.merge_file(fc, rel);
                    }
                    let done = done_counter.fetch_add(1, Ordering::Relaxed) + 1;
                    if done % 6 == 0 || done == mca_total {
                        on_progress(ScanProgress {
                            stage: "deep_mca".into(),
                            message: format!("Scanning Anvil chunks ({done}/{mca_total})..."),
                            files_done: done,
                            files_total: mca_total,
                            chunks_scanned: chunks_counter.load(Ordering::Relaxed),
                            elapsed_ms: started.elapsed().as_millis(),
                        });
                    }
                    acc
                })
                .reduce(Collector::default, |mut a, b| {
                    a.merge(b);
                    a
                })
        })
    } else {
        let mut acc = Collector::default();
        for (fp, rel) in &mca_files {
            if let Ok(file) = File::open(fp) {
                let mut reader = BufReader::with_capacity(64 * 1024, file);
                let coords = fp
                    .file_name()
                    .and_then(|s| s.to_str())
                    .and_then(parse_region_coords);
                let parent = fp.parent();
                let ext_fetcher = |cx: i32, cz: i32| -> Option<Vec<u8>> {
                    let dir = parent?;
                    fs::read(dir.join(format!("c.{cx}.{cz}.mcc"))).ok()
                };
                let fc = scan_mca_reader(
                    &mut reader,
                    coords,
                    Some(&ext_fetcher),
                    &chunks_counter,
                    &be_counter,
                );
                acc.merge_file(fc, rel);
            }
            let done = done_counter.fetch_add(1, Ordering::Relaxed) + 1;
            if done % 6 == 0 || done == mca_total {
                on_progress(ScanProgress {
                    stage: "deep_mca".into(),
                    message: format!("Scanning Anvil chunks ({done}/{mca_total})..."),
                    files_done: done,
                    files_total: mca_total,
                    chunks_scanned: chunks_counter.load(Ordering::Relaxed),
                    elapsed_ms: started.elapsed().as_millis(),
                });
            }
        }
        acc
    };
    drop(mca_files);

    collector.merge(merged_mca);
    meta.total_chunks_scanned = chunks_counter.load(Ordering::Relaxed);
    meta.total_block_entities_scanned = be_counter.load(Ordering::Relaxed);
    Ok(finalize_result(collector, meta, started))
}

fn scan_zip(
    zip_path: &Path,
    on_progress: &(dyn Fn(ScanProgress) + Sync),
) -> Result<ScanResult, String> {
    let started = Instant::now();
    let file = File::open(zip_path).map_err(|e| format!("Could not open ZIP: {e}"))?;
    let mut archive = zip::ZipArchive::new(file).map_err(|e| format!("Invalid ZIP archive: {e}"))?;
    let total = archive.len();

    let zip_stem = zip_path
        .file_stem()
        .and_then(|s| s.to_str())
        .unwrap_or("")
        .to_string();

    let mut meta = ScanMetadata {
        level_name: if zip_stem.is_empty() {
            "World Archive".into()
        } else {
            zip_stem.clone()
        },
        folder_name: zip_stem,
        mc_version: "Unknown".into(),
        data_version: 0,
        loader: "unknown".into(),
        dimensions: Vec::new(),
        total_mca_files: 0,
        total_chunks_scanned: 0,
        total_block_entities_scanned: 0,
        sibling_folders: Vec::new(),
        skipped_binary_caches: Vec::new(),
        elapsed_ms: 0,
    };

    let mut collector = Collector::default();
    let chunks_counter = AtomicUsize::new(0);
    let be_counter = AtomicUsize::new(0);
    let mut buf = Vec::with_capacity(64 * 1024);

    // Pre-index root prefix (directory containing level.dat) and any external .mcc chunks
    let mut root_prefix = String::new();
    let mut mcc_entries: HashMap<String, usize> = HashMap::new();
    for i in 0..total {
        if let Ok(zf) = archive.by_index(i) {
            if zf.is_dir() {
                continue;
            }
            let name = zf.name().replace('\\', "/");
            let low = name.to_ascii_lowercase();
            if root_prefix.is_empty() {
                if low == "level.dat" {
                    root_prefix.clear();
                } else if let Some(pos) = low.rfind("/level.dat") {
                    if pos + 10 == low.len() {
                        root_prefix = format!("{}/", &name[..pos]);
                    }
                }
            }
            if low.ends_with(".mcc") {
                mcc_entries.insert(low, i);
            }
        }
    }

    for i in 0..total {
        let Ok(mut zf) = archive.by_index(i) else {
            continue;
        };
        if zf.is_dir() {
            continue;
        }
        let name = zf.name().replace('\\', "/");
        let rel = if !root_prefix.is_empty() && name.starts_with(&root_prefix) {
            &name[root_prefix.len()..]
        } else {
            name.as_str()
        };
        let low = rel.to_ascii_lowercase();
        let full_low = name.to_ascii_lowercase();
        let fname = Path::new(rel)
            .file_name()
            .and_then(|s| s.to_str())
            .unwrap_or(rel);
        let fname_low = fname.to_ascii_lowercase();
        if i % 8 == 0 || i + 1 == total {
            on_progress(ScanProgress {
                stage: "deep_mca".into(),
                message: format!("Scanning archive ({}/{total})...", i + 1),
                files_done: i + 1,
                files_total: total,
                chunks_scanned: chunks_counter.load(Ordering::Relaxed),
                elapsed_ms: started.elapsed().as_millis(),
            });
        }
        if low.ends_with(".sqlite") || low.ends_with(".sqlite-wal") || low.ends_with(".sqlite-shm") {
            meta.skipped_binary_caches.push(fname.to_string());
            continue;
        }
        if let Some((mod_id, label)) = known_sibling_mod_id(&low) {
            if !meta.sibling_folders.iter().any(|s| s.eq_ignore_ascii_case(label)) {
                meta.sibling_folders.push(label.to_string());
            }
            collector.add(mod_id.to_string(), "sibling folder", label, rel.to_string());
        }
        if let Some(after) = low.strip_prefix("dimensions/") {
            let mut parts = after.split('/');
            if let (Some(ns), Some(dim)) = (parts.next(), parts.next()) {
                if !ns.is_empty() && !dim.is_empty() {
                    let dim_id = format!("{ns}:{dim}");
                    if !meta.dimensions.contains(&dim_id) {
                        meta.dimensions.push(dim_id.clone());
                    }
                    if let Some(mod_id) = normalize_mod_id(ns) {
                        collector.add(mod_id, "dimensions/", &format!("dimensions/{ns}/{dim}/"), dim_id);
                    }
                }
            }
        }
        if low.ends_with(".mcc") {
            continue;
        }
        buf.clear();
        if zf.read_to_end(&mut buf).is_err() {
            continue;
        }
        drop(zf);
        if low == "level.dat" || full_low.ends_with("/level.dat") {
            if let Some((dir, _)) = name.rsplit_once('/') {
                if let Some(inner) = dir.rsplit('/').next() {
                    if !inner.is_empty() {
                        meta.folder_name = inner.to_string();
                    }
                }
            }
            parse_level_dat(&buf, &mut collector, &mut meta);
        } else if low.ends_with(".mca") {
            meta.total_mca_files += 1;
            let coords = parse_region_coords(fname);
            let dir_low = full_low
                .rsplit_once('/')
                .map(|(d, _)| d.to_string())
                .unwrap_or_default();
            let mut cur = IoCursor::new(buf.as_slice());
            let archive_ref = std::cell::RefCell::new(&mut archive);
            let ext_fetcher = |cx: i32, cz: i32| -> Option<Vec<u8>> {
                let key = if dir_low.is_empty() {
                    format!("c.{cx}.{cz}.mcc")
                } else {
                    format!("{dir_low}/c.{cx}.{cz}.mcc")
                };
                let idx = *mcc_entries.get(&key)?;
                let mut arch = archive_ref.borrow_mut();
                let mut ext_zf = arch.by_index(idx).ok()?;
                let mut ext_buf = Vec::new();
                ext_zf.read_to_end(&mut ext_buf).ok()?;
                Some(ext_buf)
            };
            let fc = scan_mca_reader(
                &mut cur,
                coords,
                if mcc_entries.is_empty() {
                    None
                } else {
                    Some(&ext_fetcher)
                },
                &chunks_counter,
                &be_counter,
            );
            collector.merge_file(fc, &name);
        } else if is_world_data_dat(&low, &fname_low)
            || (low.ends_with(".dat") && !low.ends_with("_old.dat") && low.starts_with("playerdata/"))
        {
            let mut raw = Vec::new();
            let nbt_bytes = if buf.starts_with(&[0x1f, 0x8b]) {
                GzDecoder::new(buf.as_slice()).read_to_end(&mut raw).ok().map(|_| raw.as_slice())
            } else {
                Some(buf.as_slice())
            };
            if let Some(nb) = nbt_bytes {
                if let Some(tag) = parse_nbt_strings(nb) {
                    let src = if low.starts_with("playerdata/") {
                        "playerdata/"
                    } else {
                        "data/*.dat"
                    };
                    collect_nbt_hits(&tag, src, rel, &mut collector);
                }
            }
        } else if low.ends_with(".json") && (low.starts_with("advancements/") || low.starts_with("stats/")) {
            let text = String::from_utf8_lossy(&buf);
            let src = if low.starts_with("advancements/") {
                "advancements/"
            } else {
                "stats/"
            };
            scan_json_keys(&text, src, &name, &mut collector);
        } else if low.starts_with("datapacks/") {
            if low.ends_with(".zip") {
                scan_datapack_zip_bytes(&buf, rel, &mut collector);
            } else if let Some(pos) = low.find("/data/") {
                if let Some(ns) = low[pos + 6..].split('/').next() {
                    if let Some(mod_id) = normalize_mod_id(ns) {
                        collector.add(mod_id, "datapacks/", rel, rel.to_string());
                    }
                }
            }
        } else if let Some(mod_id) = extract_config_mod_id(&low, &fname_low) {
            collector.add(mod_id.clone(), "serverconfig/", rel, mod_id);
        } else if known_sibling_mod_id(&low).is_some() {
            if fname_low.ends_with(".nbt") {
                let mut raw = Vec::new();
                let nbt_bytes = if buf.starts_with(&[0x1f, 0x8b]) {
                    GzDecoder::new(buf.as_slice())
                        .read_to_end(&mut raw)
                        .ok()
                        .map(|_| raw.as_slice())
                } else {
                    Some(buf.as_slice())
                };
                if let Some(nb) = nbt_bytes {
                    if let Some(tag) = parse_nbt_strings(nb) {
                        collect_nbt_hits(&tag, "mod folder NBT", rel, &mut collector);
                    }
                }
            } else if buf.len() <= 4 * 1024 * 1024
                && matches!(
                    Path::new(&fname_low).extension().and_then(|e| e.to_str()),
                    Some("snbt" | "json" | "toml" | "lua")
                )
            {
                let text = String::from_utf8_lossy(&buf);
                let mut fc = FileCollector::default();
                fc.add_embedded(&text, "mod folder data");
                collector.merge_file(fc, rel);
            }
        }
    }

    meta.total_chunks_scanned = chunks_counter.load(Ordering::Relaxed);
    meta.total_block_entities_scanned = be_counter.load(Ordering::Relaxed);
    Ok(finalize_result(collector, meta, started))
}

#[derive(Debug, Clone)]
pub struct DetectedSave {
    pub path: PathBuf,
    pub level_name: String,
    pub folder_name: String,
    pub mc_version: String,
    pub launcher: String,
    pub modified_secs: u64,
}

fn should_skip_discovery_dir(name_low: &str) -> bool {
    matches!(
        name_low,
        "region"
            | "entities"
            | "poi"
            | "dim-1"
            | "dim1"
            | "dimensions"
            | "data"
            | "playerdata"
            | "stats"
            | "advancements"
            | "datapacks"
            | "serverconfig"
            | "mods"
            | "libraries"
            | "assets"
            | "logs"
            | "resourcepacks"
            | "shaderpacks"
            | "screenshots"
            | "crash-reports"
            | "config"
            | "backups"
            | ".git"
            | "node_modules"
    )
}

fn peek_level_summary(level_dat: &Path, fallback_folder: &str) -> (String, String) {
    let Ok(bytes) = fs::read(level_dat) else {
        return (fallback_folder.to_string(), "Unknown".into());
    };
    let mut raw = Vec::new();
    let nbt_bytes = if bytes.starts_with(&[0x1f, 0x8b]) {
        GzDecoder::new(&bytes[..])
            .read_to_end(&mut raw)
            .ok()
            .map(|_| raw.as_slice())
    } else {
        Some(bytes.as_slice())
    };
    let Some(nb) = nbt_bytes else {
        return (fallback_folder.to_string(), "Unknown".into());
    };
    let Some(root) = parse_nbt(nb) else {
        return (fallback_folder.to_string(), "Unknown".into());
    };
    let data = root.get("Data");
    let level_name = data
        .and_then(|d| d.get("LevelName"))
        .and_then(Tag::as_str)
        .map(|s| s.trim())
        .filter(|s| !s.is_empty())
        .unwrap_or(fallback_folder)
        .to_string();
    let mc_version = data
        .and_then(|d| d.get("Version"))
        .and_then(|v| v.get("Name"))
        .and_then(Tag::as_str)
        .map(|s| s.trim())
        .filter(|s| !s.is_empty())
        .unwrap_or("Unknown")
        .to_string();
    (level_name, mc_version)
}

fn infer_launcher_from_save_path(world_dir: &Path, fallback_label: &str) -> String {
    let comps: Vec<String> = world_dir
        .components()
        .filter_map(|c| c.as_os_str().to_str().map(|s| s.to_string()))
        .collect();
    let low: Vec<String> = comps.iter().map(|s| s.to_ascii_lowercase()).collect();
    for i in 0..low.len() {
        let seg = low[i].as_str();
        if (seg == "modrinthapp" || seg == "com.modrinth.theseus")
            && low.get(i + 1).map(String::as_str) == Some("profiles")
        {
            if let Some(name) = comps.get(i + 2) {
                return format!("Modrinth ({name})");
            }
        }
        if seg == "curseforge"
            && low.get(i + 1).map(String::as_str) == Some("minecraft")
            && low.get(i + 2).map(String::as_str) == Some("instances")
        {
            if let Some(name) = comps.get(i + 3) {
                return format!("CurseForge ({name})");
            }
        }
        if matches!(
            seg,
            "prismlauncher" | "pollymc" | "multimc" | "ultimmc" | "fjordlauncher"
        ) && low.get(i + 1).map(String::as_str) == Some("instances")
        {
            if let Some(name) = comps.get(i + 2) {
                let brand = match seg {
                    "prismlauncher" => "Prism",
                    "pollymc" => "PollyMC",
                    "ultimmc" => "UltimMC",
                    "fjordlauncher" => "Fjord",
                    _ => "MultiMC",
                };
                return format!("{brand} ({name})");
            }
        }
        if seg == ".tlauncher" {
            return "Legacy Launcher".into();
        }
        if seg == "versions" && low.get(i + 2).map(String::as_str) == Some("saves") {
            if let Some(ver) = comps.get(i + 1) {
                return format!("Versioned ({ver})");
            }
        }
        if seg == "instances" && low.get(i + 2).map(String::as_str) == Some("saves") {
            if let Some(inst) = comps.get(i + 1) {
                return format!("Instance ({inst})");
            }
        }
    }
    fallback_label.to_string()
}

fn push_world_if_valid(
    world_dir: &Path,
    launcher: &str,
    seen: &mut HashSet<PathBuf>,
    out: &mut Vec<DetectedSave>,
) {
    let level_dat = world_dir.join("level.dat");
    if !level_dat.is_file() {
        return;
    }
    let canon = fs::canonicalize(world_dir).unwrap_or_else(|_| world_dir.to_path_buf());
    if !seen.insert(canon) {
        return;
    }
    let folder_name = world_dir
        .file_name()
        .and_then(|s| s.to_str())
        .unwrap_or("world")
        .to_string();
    let (level_name, mc_version) = peek_level_summary(&level_dat, &folder_name);
    let modified_secs = fs::metadata(&level_dat)
        .or_else(|_| fs::metadata(world_dir))
        .and_then(|m| m.modified())
        .ok()
        .and_then(|t| t.duration_since(UNIX_EPOCH).ok())
        .map(|d| d.as_secs())
        .unwrap_or(0);
    out.push(DetectedSave {
        path: world_dir.to_path_buf(),
        level_name,
        folder_name,
        mc_version,
        launcher: launcher.to_string(),
        modified_secs,
    });
}

fn add_saves_from_dir(
    saves_dir: &Path,
    launcher: &str,
    seen: &mut HashSet<PathBuf>,
    out: &mut Vec<DetectedSave>,
) {
    let Ok(entries) = fs::read_dir(saves_dir) else {
        return;
    };
    for entry in entries.flatten() {
        let p = entry.path();
        if p.is_dir() {
            push_world_if_valid(&p, launcher, seen, out);
        }
    }
}

fn walk_for_saves(
    dir: &Path,
    depth: usize,
    max_depth: usize,
    fallback_label: &str,
    seen: &mut HashSet<PathBuf>,
    out: &mut Vec<DetectedSave>,
) {
    if out.len() >= 60 {
        return;
    }
    if dir.join("level.dat").is_file() {
        let label = infer_launcher_from_save_path(dir, fallback_label);
        push_world_if_valid(dir, &label, seen, out);
        return;
    }
    if depth >= max_depth {
        return;
    }
    let Ok(entries) = fs::read_dir(dir) else {
        return;
    };
    for entry in entries.flatten() {
        if out.len() >= 60 {
            break;
        }
        let p = entry.path();
        if !p.is_dir() {
            continue;
        }
        let name_low = entry.file_name().to_string_lossy().to_ascii_lowercase();
        if should_skip_discovery_dir(&name_low) {
            continue;
        }
        walk_for_saves(&p, depth + 1, max_depth, fallback_label, seen, out);
    }
}

fn read_instances_dir_from_cfg(launcher_dir: &Path) -> Option<PathBuf> {
    let Ok(entries) = fs::read_dir(launcher_dir) else {
        return None;
    };
    for entry in entries.flatten() {
        let p = entry.path();
        if !p.is_file() {
            continue;
        }
        if p.extension().and_then(|e| e.to_str()) != Some("cfg") {
            continue;
        }
        if let Ok(text) = fs::read_to_string(&p) {
            for line in text.lines() {
                if let Some(val) = line.trim().strip_prefix("InstancesDir=") {
                    let clean = val.trim().trim_matches('"').replace("\\\\", "\\");
                    if !clean.is_empty() {
                        let cand = PathBuf::from(clean);
                        if cand.is_dir() {
                            return Some(cand);
                        }
                    }
                }
            }
        }
    }
    None
}

pub fn discover_saves_in_dir(root: &Path) -> Vec<DetectedSave> {
    let mut seen = HashSet::new();
    let mut out = Vec::new();
    let fallback = root
        .file_name()
        .and_then(|s| s.to_str())
        .unwrap_or("Custom Folder");
    walk_for_saves(root, 0, 5, fallback, &mut seen, &mut out);
    out.sort_by(|a, b| {
        b.modified_secs
            .cmp(&a.modified_secs)
            .then_with(|| a.level_name.cmp(&b.level_name))
    });
    out.truncate(50);
    out
}

pub fn discover_launcher_saves(custom_roots: &[PathBuf]) -> Vec<DetectedSave> {
    let mut seen = HashSet::new();
    let mut out = Vec::new();

    let appdata = std::env::var_os("APPDATA").map(PathBuf::from);
    let local_appdata = std::env::var_os("LOCALAPPDATA").map(PathBuf::from);
    let user_home = std::env::var_os("USERPROFILE")
        .or_else(|| std::env::var_os("HOME"))
        .map(PathBuf::from);

    let mut mc_roots: Vec<PathBuf> = Vec::new();
    if let Some(ref ad) = appdata {
        mc_roots.push(ad.join(".minecraft"));
    }
    if let Some(ref home) = user_home {
        mc_roots.push(home.join(".minecraft"));
        mc_roots.push(home.join("Library").join("Application Support").join("minecraft"));
    }

    // Standard .minecraft + version-isolated folders (TLauncher, HMCL, PCL2, BakaXL)
    for mc in mc_roots {
        if !mc.is_dir() {
            continue;
        }
        add_saves_from_dir(&mc.join("saves"), ".minecraft", &mut seen, &mut out);
        if let Ok(vers) = fs::read_dir(mc.join("versions")) {
            for ent in vers.flatten() {
                let vp = ent.path();
                if vp.is_dir() {
                    let vname = ent.file_name().to_string_lossy().to_string();
                    add_saves_from_dir(
                        &vp.join("saves"),
                        &format!("Versioned ({vname})"),
                        &mut seen,
                        &mut out,
                    );
                }
            }
        }
        if let Ok(insts) = fs::read_dir(mc.join("instances")) {
            for ent in insts.flatten() {
                let ip = ent.path();
                if ip.is_dir() {
                    let iname = ent.file_name().to_string_lossy().to_string();
                    add_saves_from_dir(
                        &ip.join("saves"),
                        &format!("Instance ({iname})"),
                        &mut seen,
                        &mut out,
                    );
                }
            }
        }
    }

    // Legacy Launcher / TLauncher & SKlauncher
    if let Some(ref ad) = appdata {
        let tl = ad.join(".tlauncher");
        if tl.is_dir() {
            let legacy_game = tl.join("legacy").join("Minecraft").join("game");
            add_saves_from_dir(&legacy_game.join("saves"), "Legacy Launcher", &mut seen, &mut out);
            if let Ok(vers) = fs::read_dir(legacy_game.join("versions")) {
                for ent in vers.flatten() {
                    if ent.path().is_dir() {
                        let vname = ent.file_name().to_string_lossy().to_string();
                        add_saves_from_dir(
                            &ent.path().join("saves"),
                            &format!("Legacy ({vname})"),
                            &mut seen,
                            &mut out,
                        );
                    }
                }
            }
            add_saves_from_dir(&tl.join("mcl").join("saves"), "TLauncher", &mut seen, &mut out);
        }

        let sk = ad.join(".sklauncher");
        if sk.is_dir() {
            add_saves_from_dir(&sk.join("saves"), "SKlauncher", &mut seen, &mut out);
            if let Ok(insts) = fs::read_dir(sk.join("instances")) {
                for ent in insts.flatten() {
                    if ent.path().is_dir() {
                        let iname = ent.file_name().to_string_lossy().to_string();
                        add_saves_from_dir(
                            &ent.path().join("saves"),
                            &format!("SKlauncher ({iname})"),
                            &mut seen,
                            &mut out,
                        );
                    }
                }
            }
        }

        // Modrinth App
        for m_dir in [ad.join("ModrinthApp"), ad.join("com.modrinth.theseus")] {
            if let Ok(profs) = fs::read_dir(m_dir.join("profiles")) {
                for ent in profs.flatten() {
                    if ent.path().is_dir() {
                        let pname = ent.file_name().to_string_lossy().to_string();
                        add_saves_from_dir(
                            &ent.path().join("saves"),
                            &format!("Modrinth ({pname})"),
                            &mut seen,
                            &mut out,
                        );
                    }
                }
            }
        }

        // ATLauncher / GDLauncher / Technic / Feather
        if let Ok(insts) = fs::read_dir(ad.join("ATLauncher").join("instances")) {
            for ent in insts.flatten() {
                if ent.path().is_dir() {
                    let iname = ent.file_name().to_string_lossy().to_string();
                    add_saves_from_dir(
                        &ent.path().join("saves"),
                        &format!("ATLauncher ({iname})"),
                        &mut seen,
                        &mut out,
                    );
                }
            }
        }
        for gd in ["gdlauncher_next", "gdlauncher_carbon"] {
            if let Ok(insts) = fs::read_dir(ad.join(gd).join("instances")) {
                for ent in insts.flatten() {
                    if ent.path().is_dir() {
                        let iname = ent.file_name().to_string_lossy().to_string();
                        add_saves_from_dir(
                            &ent.path().join("saves"),
                            &format!("GDLauncher ({iname})"),
                            &mut seen,
                            &mut out,
                        );
                    }
                }
            }
        }
        if let Ok(packs) = fs::read_dir(ad.join(".technic").join("modpacks")) {
            for ent in packs.flatten() {
                if ent.path().is_dir() {
                    let pname = ent.file_name().to_string_lossy().to_string();
                    add_saves_from_dir(
                        &ent.path().join("saves"),
                        &format!("Technic ({pname})"),
                        &mut seen,
                        &mut out,
                    );
                }
            }
        }
        add_saves_from_dir(&ad.join(".feather").join("saves"), "Feather", &mut seen, &mut out);

        // Prism / MultiMC & cracked forks (PollyMC, UltimMC, FjordLauncher)
        for (folder, brand) in [
            ("PrismLauncher", "Prism"),
            ("PollyMC", "PollyMC"),
            ("MultiMC", "MultiMC"),
            ("UltimMC", "UltimMC"),
            ("FjordLauncher", "Fjord"),
        ] {
            let base = ad.join(folder);
            if !base.is_dir() {
                continue;
            }
            let inst_root = read_instances_dir_from_cfg(&base).unwrap_or_else(|| base.join("instances"));
            if let Ok(insts) = fs::read_dir(&inst_root) {
                for ent in insts.flatten() {
                    let ip = ent.path();
                    if !ip.is_dir() {
                        continue;
                    }
                    let iname = ent.file_name().to_string_lossy().to_string();
                    let label = format!("{brand} ({iname})");
                    add_saves_from_dir(&ip.join(".minecraft").join("saves"), &label, &mut seen, &mut out);
                    add_saves_from_dir(&ip.join("minecraft").join("saves"), &label, &mut seen, &mut out);
                }
            }
        }
    }

    // CurseForge + FTB App
    if let Some(ref home) = user_home {
        for cf_root in [
            home.join("curseforge").join("minecraft").join("Instances"),
            home.join("Documents").join("Curse").join("Minecraft").join("Instances"),
        ] {
            if let Ok(insts) = fs::read_dir(cf_root) {
                for ent in insts.flatten() {
                    if ent.path().is_dir() {
                        let iname = ent.file_name().to_string_lossy().to_string();
                        add_saves_from_dir(
                            &ent.path().join("saves"),
                            &format!("CurseForge ({iname})"),
                            &mut seen,
                            &mut out,
                        );
                    }
                }
            }
        }
    }
    if let Some(ref lad) = local_appdata {
        if let Ok(insts) = fs::read_dir(lad.join(".ftba").join("instances")) {
            for ent in insts.flatten() {
                if ent.path().is_dir() {
                    let iname = ent.file_name().to_string_lossy().to_string();
                    add_saves_from_dir(
                        &ent.path().join("saves"),
                        &format!("FTB ({iname})"),
                        &mut seen,
                        &mut out,
                    );
                }
            }
        }
    }

    // User-added portable / custom launcher folders
    for root in custom_roots {
        if root.is_dir() {
            let fallback = root
                .file_name()
                .and_then(|s| s.to_str())
                .unwrap_or("Custom Folder");
            walk_for_saves(root, 0, 4, fallback, &mut seen, &mut out);
        }
    }

    out.sort_by(|a, b| {
        b.modified_secs
            .cmp(&a.modified_secs)
            .then_with(|| a.level_name.cmp(&b.level_name))
    });
    out.truncate(50);
    out
}
