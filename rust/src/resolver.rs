use crate::scanner::{DetectedMod, EvidenceRecord, ModBucket, ScanMetadata};
use serde::{Deserialize, Serialize};
use std::collections::HashMap;
use std::fs;
use std::path::PathBuf;
use std::time::{Duration, SystemTime, UNIX_EPOCH};

const USER_AGENT: &str = "Indexa/1.0 (desktop-minecraft-save-scanner)";
const MAX_CACHE_ENTRIES: usize = 500;
const CACHE_TTL_SECS: u64 = 60 * 60 * 24 * 14;
const MAX_CACHED_SUMMARY_CHARS: usize = 160;

#[derive(Debug, Clone, Serialize)]
pub struct ResolvedLink {
    pub title: String,
    pub summary: String,
    pub url: String,
    pub downloads: u64,
    pub match_confidence: String,
}

#[derive(Debug, Clone, Serialize)]
pub struct ResolvedMod {
    pub id: String,
    pub display_name: String,
    pub detected_version: Option<String>,
    pub bucket: ModBucket,
    pub is_client_only: bool,
    pub total_hits: usize,
    pub evidence: Vec<EvidenceRecord>,
    pub modrinth: Option<ResolvedLink>,
    pub curseforge: Option<ResolvedLink>,
}

impl ResolvedMod {
    pub fn from_detected(d: DetectedMod) -> Self {
        let display_name = humanize_id(&d.id);
        Self {
            id: d.id,
            display_name,
            detected_version: d.detected_version,
            bucket: d.bucket,
            is_client_only: d.is_client_only,
            total_hits: d.total_hits,
            evidence: d.evidence,
            modrinth: None,
            curseforge: None,
        }
    }
}

pub fn make_agent() -> ureq::Agent {
    ureq::AgentBuilder::new()
        .timeout_connect(Duration::from_secs(4))
        .timeout_read(Duration::from_secs(4))
        .timeout_write(Duration::from_secs(4))
        .build()
}

fn humanize_id(id: &str) -> String {
    id.split(|c| c == '_' || c == '-')
        .filter(|s| !s.is_empty())
        .map(|part| {
            let mut chars = part.chars();
            match chars.next() {
                None => String::new(),
                Some(first) => first.to_ascii_uppercase().to_string() + chars.as_str(),
            }
        })
        .collect::<Vec<_>>()
        .join(" ")
}

fn modrinth_slug_hint(id: &str) -> Option<&'static str> {
    match id {
        "farmersdelight" => Some("farmers-delight"),
        "sophisticatedbackpacks" => Some("sophisticated-backpacks"),
        "forgified_fabric_api" => Some("forgified-fabric-api"),
        "ars_nouveau" => Some("ars-nouveau"),
        "mr_dungeons_andtaverns" => Some("dungeons-and-taverns"),
        "nova_structures" => Some("dungeons-and-taverns"),
        "jei" => Some("jei"),
        "iris" => Some("iris"),
        "sodium" => Some("sodium"),
        "create" => Some("create"),
        "waystones" => Some("waystones"),
        "mekanism" => Some("mekanism"),
        "botania" => Some("botania"),
        "alexscaves" => Some("alexs-caves"),
        "alexsmobs" => Some("alexs-mobs"),
        "quark" => Some("quark"),
        "supplementaries" => Some("supplementaries"),
        _ => None,
    }
}

fn normalize_key(s: &str) -> String {
    s.chars()
        .filter(|c| c.is_ascii_alphanumeric())
        .map(|c| c.to_ascii_lowercase())
        .collect()
}

fn parse_modrinth_project(json: &serde_json::Value) -> Option<(String, ResolvedLink)> {
    let slug = json.get("slug").and_then(|v| v.as_str())?;
    let title = json
        .get("title")
        .and_then(|v| v.as_str())
        .unwrap_or(slug)
        .to_string();
    let summary = json
        .get("description")
        .and_then(|v| v.as_str())
        .unwrap_or("")
        .to_string();
    let downloads = json.get("downloads").and_then(|v| v.as_u64()).unwrap_or(0);
    Some((
        slug.to_string(),
        ResolvedLink {
            title,
            summary,
            url: format!("https://modrinth.com/mod/{slug}"),
            downloads,
            match_confidence: "exact".into(),
        },
    ))
}

fn candidate_slugs(mod_id: &str) -> Vec<String> {
    let mut slugs = Vec::with_capacity(3);
    if let Some(hint) = modrinth_slug_hint(mod_id) {
        slugs.push(hint.to_string());
    }
    let hyphen = mod_id.replace('_', "-");
    if !slugs.contains(&hyphen) {
        slugs.push(hyphen);
    }
    if !slugs.iter().any(|s| s == mod_id) {
        slugs.push(mod_id.to_string());
    }
    slugs
}

/// Resolves as many mod IDs as possible in bulk via Modrinth's `/v2/projects?ids=[...]` endpoint.
pub fn resolve_modrinth_batch(
    agent: &ureq::Agent,
    mod_ids: &[String],
) -> HashMap<String, ResolvedLink> {
    let mut all_slugs: Vec<String> = Vec::with_capacity(mod_ids.len() * 2);
    let mut seen = std::collections::HashSet::with_capacity(mod_ids.len() * 2);
    for id in mod_ids {
        for slug in candidate_slugs(id) {
            if seen.insert(slug.clone()) {
                all_slugs.push(slug);
            }
        }
    }

    let mut by_slug: HashMap<String, ResolvedLink> = HashMap::new();
    let mut by_norm: HashMap<String, ResolvedLink> = HashMap::new();

    for chunk in all_slugs.chunks(60) {
        let Ok(ids_json) = serde_json::to_string(chunk) else {
            continue;
        };
        let url = format!(
            "https://api.modrinth.com/v2/projects?ids={}",
            url_encode(&ids_json)
        );
        let Ok(resp) = agent.get(&url).set("User-Agent", USER_AGENT).call() else {
            continue;
        };
        let Ok(serde_json::Value::Array(arr)) = resp.into_json::<serde_json::Value>() else {
            continue;
        };
        for item in arr {
            if let Some((slug, link)) = parse_modrinth_project(&item) {
                let norm_slug = normalize_key(&slug);
                let norm_title = normalize_key(&link.title);
                by_norm.entry(norm_slug).or_insert_with(|| link.clone());
                by_norm.entry(norm_title).or_insert_with(|| link.clone());
                by_slug.insert(slug, link);
            }
        }
    }

    let mut matched = HashMap::new();
    for id in mod_ids {
        let mut found: Option<ResolvedLink> = None;
        for slug in candidate_slugs(id) {
            if let Some(link) = by_slug.get(&slug) {
                found = Some(link.clone());
                break;
            }
        }
        if found.is_none() {
            let norm = normalize_key(id);
            if let Some(link) = by_norm.get(&norm) {
                found = Some(link.clone());
            }
        }
        if let Some(link) = found {
            matched.insert(id.clone(), link);
        }
    }
    matched
}

/// Fallback search lookup for IDs missed by the batch slug query.
pub fn resolve_modrinth_search(agent: &ureq::Agent, mod_id: &str) -> Option<ResolvedLink> {
    let query = mod_id.replace('_', " ");
    let search_url = format!(
        "https://api.modrinth.com/v2/search?query={}&index=downloads&limit=5",
        url_encode(&query)
    );
    let resp = agent
        .get(&search_url)
        .set("User-Agent", USER_AGENT)
        .call()
        .ok()?;
    let json = resp.into_json::<serde_json::Value>().ok()?;
    let hits = json.get("hits")?.as_array()?;
    let target = normalize_key(mod_id);
    for hit in hits {
        let slug = hit.get("slug").and_then(|v| v.as_str()).unwrap_or("");
        let title = hit.get("title").and_then(|v| v.as_str()).unwrap_or("");
        if normalize_key(slug) == target || normalize_key(title) == target {
            return Some(ResolvedLink {
                title: title.to_string(),
                summary: hit
                    .get("description")
                    .and_then(|v| v.as_str())
                    .unwrap_or("")
                    .to_string(),
                url: format!("https://modrinth.com/mod/{slug}"),
                downloads: hit.get("downloads").and_then(|v| v.as_u64()).unwrap_or(0),
                match_confidence: "exact".into(),
            });
        }
    }
    None
}

pub fn resolve_curseforge_proxy(
    agent: &ureq::Agent,
    proxy_base: &str,
    mod_id: &str,
) -> Option<ResolvedLink> {
    let base = proxy_base.trim().trim_end_matches('/');
    if base.is_empty() {
        return None;
    }
    let url = format!(
        "{base}/v1/mods/search?gameId=432&pageSize=5&searchFilter={}",
        url_encode(mod_id)
    );
    let resp = agent
        .get(&url)
        .set("User-Agent", USER_AGENT)
        .call()
        .ok()?;
    let json = resp.into_json::<serde_json::Value>().ok()?;
    let data = json.get("data")?.as_array()?;
    let target = normalize_key(mod_id);
    for item in data {
        let slug = item.get("slug").and_then(|v| v.as_str()).unwrap_or("");
        let name = item.get("name").and_then(|v| v.as_str()).unwrap_or("");
        if normalize_key(slug) == target || normalize_key(name) == target {
            let link = item
                .get("links")
                .and_then(|l| l.get("websiteUrl"))
                .and_then(|v| v.as_str())
                .map(str::to_string)
                .unwrap_or_else(|| format!("https://www.curseforge.com/minecraft/mc-mods/{slug}"));
            return Some(ResolvedLink {
                title: name.to_string(),
                summary: item
                    .get("summary")
                    .and_then(|v| v.as_str())
                    .unwrap_or("")
                    .to_string(),
                url: link,
                downloads: item.get("downloadCount").and_then(|v| v.as_u64()).unwrap_or(0),
                match_confidence: "exact".into(),
            });
        }
    }
    None
}

fn url_encode(input: &str) -> String {
    let mut out = String::with_capacity(input.len() + input.len() / 2);
    for b in input.bytes() {
        if b.is_ascii_alphanumeric() || matches!(b, b'-' | b'_' | b'.' | b'~') {
            out.push(b as char);
        } else if b == b' ' {
            out.push_str("%20");
        } else {
            out.push_str(&format!("%{b:02X}"));
        }
    }
    out
}

pub fn build_markdown_report(meta: &ScanMetadata, mods: &[ResolvedMod]) -> String {
    let mut s = String::new();
    if meta.folder_name.is_empty() {
        s.push_str(&format!("# {}\n\n", meta.level_name));
    } else {
        s.push_str(&format!("# {} ({})\n\n", meta.level_name, meta.folder_name));
        s.push_str(&format!("- **Folder**: `{}`\n", meta.folder_name));
    }
    s.push_str(&format!(
        "- **Version**: {} ({})\n- **DataVersion**: {}\n- **Mods**: {}\n- **Chunks scanned**: {}\n- **Block entities**: {}\n- **Dimensions**: {}\n\n",
        meta.mc_version,
        meta.loader,
        meta.data_version,
        mods.len(),
        meta.total_chunks_scanned,
        meta.total_block_entities_scanned,
        meta.dimensions.join(", ")
    ));
    for bucket in [
        ModBucket::Active,
        ModBucket::RequiredDependency,
        ModBucket::HistoricalRemoved,
        ModBucket::Unresolved,
    ] {
        let items: Vec<&ResolvedMod> = mods.iter().filter(|m| m.bucket == bucket).collect();
        if items.is_empty() {
            continue;
        }
        s.push_str(&format!("## {} ({})\n\n", bucket.part_label(), items.len()));
        for m in items {
            let ver = m.detected_version.as_deref().unwrap_or("unversioned");
            s.push_str(&format!("### {} (`{}@{}`)\n\n", m.display_name, m.id, ver));
            if let Some(link) = m.modrinth.as_ref().or(m.curseforge.as_ref()) {
                if !link.summary.is_empty() {
                    s.push_str(&format!("{}\n\n", link.summary));
                }
            }
            if let Some(mr) = &m.modrinth {
                s.push_str(&format!("- [Modrinth]({})\n", mr.url));
            }
            if let Some(cf) = &m.curseforge {
                s.push_str(&format!("- [CurseForge]({})\n", cf.url));
            }
            if !m.evidence.is_empty() {
                s.push_str("\n| Source | Location | Hits | Samples |\n| --- | --- | ---: | --- |\n");
                for ev in &m.evidence {
                    s.push_str(&format!(
                        "| {} | `{}` | {} | {} |\n",
                        ev.source,
                        ev.location,
                        ev.hit_count,
                        ev.samples.join(", ")
                    ));
                }
                s.push('\n');
            }
        }
    }
    s
}

pub fn build_json_report(meta: &ScanMetadata, mods: &[ResolvedMod]) -> Result<String, String> {
    #[derive(Serialize)]
    struct Report<'a> {
        metadata: &'a ScanMetadata,
        mods: &'a [ResolvedMod],
    }
    serde_json::to_string_pretty(&Report { metadata: meta, mods }).map_err(|e| e.to_string())
}

pub fn build_csv_report(mods: &[ResolvedMod]) -> String {
    let mut s = String::from("id,name,version,bucket,client_only,hits,modrinth_url,curseforge_url\n");
    for m in mods {
        let mr = m.modrinth.as_ref().map(|l| l.url.as_str()).unwrap_or("");
        let cf = m.curseforge.as_ref().map(|l| l.url.as_str()).unwrap_or("");
        let ver = m.detected_version.as_deref().unwrap_or("");
        s.push_str(&format!(
            "\"{}\",\"{}\",\"{}\",\"{}\",{},{},\"{}\",\"{}\"\n",
            m.id.replace('"', "\"\""),
            m.display_name.replace('"', "\"\""),
            ver.replace('"', "\"\""),
            m.bucket.label(),
            m.is_client_only,
            m.total_hits,
            mr.replace('"', "\"\""),
            cf.replace('"', "\"\"")
        ));
    }
    s
}

#[derive(Clone, Serialize, Deserialize)]
struct CachedModEntry {
    t: String,
    s: String,
    u: String,
    d: u64,
    c: String,
    ts: u64,
}

#[derive(Default)]
pub struct LookupCache {
    entries: HashMap<String, CachedModEntry>,
    dirty: bool,
}

impl LookupCache {
    pub fn get_modrinth(&self, mod_id: &str) -> Option<ResolvedLink> {
        let key = format!("mr:{mod_id}");
        self.entries.get(&key).map(Self::to_link)
    }

    pub fn get_curseforge(&self, mod_id: &str) -> Option<ResolvedLink> {
        let key = format!("cf:{mod_id}");
        self.entries.get(&key).map(Self::to_link)
    }

    pub fn insert_modrinth(&mut self, mod_id: &str, link: &ResolvedLink) {
        let key = format!("mr:{mod_id}");
        self.entries.insert(key, Self::from_link(link));
        self.dirty = true;
    }

    pub fn insert_curseforge(&mut self, mod_id: &str, link: &ResolvedLink) {
        let key = format!("cf:{mod_id}");
        self.entries.insert(key, Self::from_link(link));
        self.dirty = true;
    }

    pub fn is_dirty(&self) -> bool {
        self.dirty
    }

    fn from_link(link: &ResolvedLink) -> CachedModEntry {
        CachedModEntry {
            t: link.title.clone(),
            s: compact_summary(&link.summary),
            u: link.url.clone(),
            d: link.downloads,
            c: link.match_confidence.clone(),
            ts: now_unix_secs(),
        }
    }

    fn to_link(e: &CachedModEntry) -> ResolvedLink {
        ResolvedLink {
            title: e.t.clone(),
            summary: e.s.clone(),
            url: e.u.clone(),
            downloads: e.d,
            match_confidence: e.c.clone(),
        }
    }
}

fn now_unix_secs() -> u64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_secs())
        .unwrap_or(0)
}

fn compact_summary(summary: &str) -> String {
    let trimmed = summary.trim();
    let count = trimmed.chars().count();
    if count <= MAX_CACHED_SUMMARY_CHARS {
        return trimmed.to_string();
    }
    let mut out: String = trimmed.chars().take(MAX_CACHED_SUMMARY_CHARS - 1).collect();
    let trimmed_end = out.trim_end().to_string();
    out = trimmed_end;
    out.push('…');
    out
}

fn lookup_cache_path() -> Option<PathBuf> {
    let base = std::env::var_os("APPDATA")
        .or_else(|| std::env::var_os("LOCALAPPDATA"))
        .or_else(|| std::env::var_os("XDG_CONFIG_HOME"))
        .or_else(|| {
            std::env::var_os("HOME").map(|h| PathBuf::from(h).join(".config").into_os_string())
        })?;
    Some(PathBuf::from(base).join("Indexa").join("lookup_cache.json"))
}

pub fn load_lookup_cache() -> LookupCache {
    let Some(path) = lookup_cache_path() else {
        return LookupCache::default();
    };
    let Ok(raw) = fs::read_to_string(path) else {
        return LookupCache::default();
    };
    let Ok(mut map) = serde_json::from_str::<HashMap<String, CachedModEntry>>(&raw) else {
        return LookupCache::default();
    };
    let now = now_unix_secs();
    map.retain(|_, v| !v.u.is_empty() && now.saturating_sub(v.ts) < CACHE_TTL_SECS);
    LookupCache {
        entries: map,
        dirty: false,
    }
}

pub fn save_lookup_cache(cache: &LookupCache) {
    let Some(path) = lookup_cache_path() else {
        return;
    };
    let now = now_unix_secs();
    let mut pairs: Vec<(&String, &CachedModEntry)> = cache
        .entries
        .iter()
        .filter(|(_, v)| !v.u.is_empty() && now.saturating_sub(v.ts) < CACHE_TTL_SECS)
        .collect();
    if pairs.is_empty() {
        let _ = fs::remove_file(path);
        return;
    }
    pairs.sort_by(|a, b| b.1.ts.cmp(&a.1.ts));
    pairs.truncate(MAX_CACHE_ENTRIES);
    let mut compacted: HashMap<&str, &CachedModEntry> = HashMap::with_capacity(pairs.len());
    for (k, v) in pairs {
        compacted.insert(k.as_str(), v);
    }
    if let Some(parent) = path.parent() {
        let _ = fs::create_dir_all(parent);
    }
    if let Ok(json) = serde_json::to_string(&compacted) {
        let _ = fs::write(path, json);
    }
}

pub fn clear_lookup_cache() {
    if let Some(path) = lookup_cache_path() {
        let _ = fs::remove_file(path);
    }
}

pub fn lookup_cache_stats() -> (usize, u64) {
    let Some(path) = lookup_cache_path() else {
        return (0, 0);
    };
    let Ok(raw) = fs::read_to_string(&path) else {
        return (0, 0);
    };
    let bytes = raw.len() as u64;
    let now = now_unix_secs();
    let count = serde_json::from_str::<HashMap<String, CachedModEntry>>(&raw)
        .map(|m| {
            m.values()
                .filter(|v| !v.u.is_empty() && now.saturating_sub(v.ts) < CACHE_TTL_SECS)
                .count()
        })
        .unwrap_or(0);
    (count, bytes)
}
