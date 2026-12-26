use crate::scanner::{DetectedMod, DetectedSave, EvidenceRecord, ModBucket, ScanMetadata, ScanProgress, ScanResult};
use std::collections::{HashMap, HashSet};
use std::fs::{self, File};
use std::io::{Read, Seek, SeekFrom};
use std::path::{Path, PathBuf};
use std::time::{Instant, UNIX_EPOCH};

const MAX_SAMPLES: usize = 6;
const MAX_EVIDENCE_PER_MOD: usize = 12;

/// Decompress EA RefPack (QFS, header 0x10FB) bytes used inside Sims 3 DBPF v2.0 entries.
fn decompress_refpack(data: &[u8]) -> Option<Vec<u8>> {
    if data.len() < 5 {
        return None;
    }
    let flags = data[0];
    if data[1] != 0xFB {
        return None;
    }
    let mut pos = 2;
    let size_bytes = if (flags & 0x80) != 0 { 4 } else { 3 };
    if (flags & 0x01) != 0 {
        // Optional compressed size header precedes uncompressed size
        pos += size_bytes;
    }
    if pos + size_bytes > data.len() {
        return None;
    }
    let mut out_len = 0usize;
    for _ in 0..size_bytes {
        out_len = (out_len << 8) | data[pos] as usize;
        pos += 1;
    }
    if out_len > 64 * 1024 * 1024 {
        return None;
    }

    let mut out = Vec::with_capacity(out_len.min(4 * 1024 * 1024));
    while pos < data.len() {
        let b0 = data[pos];
        pos += 1;
        let (num_plain, num_copy, copy_offset) = if (b0 & 0x80) == 0 {
            if pos >= data.len() {
                break;
            }
            let b1 = data[pos];
            pos += 1;
            let plain = (b0 & 0x03) as usize;
            let copy = (((b0 & 0x1C) >> 2) + 3) as usize;
            let off = (((b0 & 0x60) as usize) << 3) + b1 as usize + 1;
            (plain, copy, off)
        } else if (b0 & 0x40) == 0 {
            if pos + 1 >= data.len() {
                break;
            }
            let b1 = data[pos];
            let b2 = data[pos + 1];
            pos += 2;
            let plain = ((b1 >> 6) & 0x03) as usize;
            let copy = ((b0 & 0x3F) + 4) as usize;
            let off = (((b1 & 0x3F) as usize) << 8) + b2 as usize + 1;
            (plain, copy, off)
        } else if (b0 & 0x20) == 0 {
            if pos + 2 >= data.len() {
                break;
            }
            let b1 = data[pos];
            let b2 = data[pos + 1];
            let b3 = data[pos + 2];
            pos += 3;
            let plain = (b0 & 0x03) as usize;
            let copy = (((b0 & 0x0C) as usize) << 6) + b3 as usize + 5;
            let off = (((b0 & 0x10) as usize) << 12) + ((b1 as usize) << 8) + b2 as usize + 1;
            (plain, copy, off)
        } else if b0 <= 0xFB {
            let plain = (((b0 & 0x1F) + 1) << 2) as usize;
            (plain, 0, 0)
        } else {
            let plain = (b0 & 0x03) as usize;
            if pos + plain <= data.len() {
                out.extend_from_slice(&data[pos..pos + plain]);
            }
            break;
        };

        if num_plain > 0 {
            if pos + num_plain > data.len() {
                break;
            }
            out.extend_from_slice(&data[pos..pos + num_plain]);
            pos += num_plain;
        }
        if num_copy > 0 {
            if copy_offset == 0 || copy_offset > out.len() {
                break;
            }
            for _ in 0..num_copy {
                let idx = out.len() - copy_offset;
                let byte = out[idx];
                out.push(byte);
            }
        }
        if out.len() >= out_len {
            break;
        }
    }
    Some(out)
}

#[derive(Default)]
struct Sims3Collector {
    total_hits: HashMap<String, usize>,
    evidence: HashMap<String, Vec<EvidenceRecord>>,
}

impl Sims3Collector {
    fn add(&mut self, mod_id: String, source: &'static str, location: &str, sample: String) {
        *self.total_hits.entry(mod_id.clone()).or_insert(0) += 1;
        let list = self.evidence.entry(mod_id).or_default();
        if let Some(existing) = list
            .iter_mut()
            .find(|e| e.source == source && e.location == location)
        {
            existing.hit_count += 1;
            if existing.samples.len() < MAX_SAMPLES && !existing.samples.contains(&sample) {
                existing.samples.push(sample);
            }
        } else {
            list.push(EvidenceRecord {
                source: source.to_string(),
                location: location.to_string(),
                hit_count: 1,
                samples: vec![sample],
            });
            if list.len() > MAX_EVIDENCE_PER_MOD * 2 {
                list.sort_by(|a, b| b.hit_count.cmp(&a.hit_count));
                list.truncate(MAX_EVIDENCE_PER_MOD);
            }
        }
    }
}

fn is_ascii_ident_byte(b: u8) -> bool {
    b.is_ascii_alphanumeric() || b == b'_' || b == b'.'
}

/// Extract NRaas script mods (e.g., `NRaas.StoryProgressionSpace.Managers.Main` -> `NRaas.StoryProgression`).
fn extract_script_mod_hits(data: &[u8], location: &str, collector: &mut Sims3Collector) {
    // 1. NRaas.* (very reliable signature for NRaas script mods)
    let mut i = 0;
    let len = data.len();
    while i + 7 < len {
        if &data[i..i + 6] == b"NRaas." {
            let mut end = i + 6;
            while end < len && is_ascii_ident_byte(data[end]) && end - i < 96 {
                end += 1;
            }
            if end > i + 7 {
                if let Ok(full) = std::str::from_utf8(&data[i..end]) {
                    let after = &full[6..];
                    let seg = after.split('.').next().unwrap_or(after);
                    let clean_mod = seg.strip_suffix("Space").unwrap_or(seg);
                    if clean_mod.len() >= 3
                        && clean_mod.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'_')
                        && !matches!(clean_mod, "Common" | "Core")
                    {
                        collector.add(
                            format!("NRaas.{clean_mod}"),
                            "script mod",
                            location,
                            full.to_string(),
                        );
                    }
                }
            }
            i = end;
            continue;
        }
        i += 1;
    }

    // 2. Other recognizable third-party Sims 3 script mod namespaces
    const KNOWN_PREFIXES: &[(&[u8], &str)] = &[
        (b"LazyDuchess.", "LazyDuchess"),
        (b"Simler90.", "Simler90"),
        (b"CmarNYC.", "CmarNYC"),
        (b"Battery.", "Battery"),
        (b"Ani.", "Ani"),
        (b"Arsil.", "Arsil"),
        (b"IcarusAllsorts.", "IcarusAllsorts"),
        (b"Consort.", "Consort"),
        (b"SimsMX.", "SimsMX"),
        (b"DouglasVeiga.", "DouglasVeiga"),
        (b"Velocitygrass.", "Velocitygrass"),
        (b"NonaMena.", "NonaMena"),
        (b"Treeag.", "Treeag"),
        (b"Shimrod.", "Shimrod"),
        (b"Gamefreak130.", "Gamefreak130"),
        (b"JunJayMdM.", "JunJayMdM"),
        (b"Lyralei.", "Lyralei"),
        (b"LizCandor.", "LizCandor"),
        (b"OhRudi.", "OhRudi"),
        (b"Olomaya.", "Olomaya"),
        (b"TwoBftW.", "TwoBftW"),
        (b"PuddingFace.", "PuddingFace"),
        (b"Awesome.", "AwesomeMod"),
        (b"Kuree.", "Kuree"),
    ];
    for &(prefix, label) in KNOWN_PREFIXES {
        let mut p = 0;
        let plen = prefix.len();
        while p + plen + 2 < len {
            if let Some(rel) = data[p..].windows(plen).position(|w| w == prefix) {
                let start = p + rel;
                let mut end = start + plen;
                while end < len && is_ascii_ident_byte(data[end]) && end - start < 96 {
                    end += 1;
                }
                if end > start + plen + 1 {
                    if let Ok(full) = std::str::from_utf8(&data[start..end]) {
                        let after = &full[plen..];
                        let sub = after.split('.').next().unwrap_or("");
                        let mod_id = if sub.len() >= 3 && label != "AwesomeMod" {
                            let clean = sub.strip_suffix("Space").unwrap_or(sub);
                            format!("{label}.{clean}")
                        } else {
                            label.to_string()
                        };
                        collector.add(mod_id, "script mod", location, full.to_string());
                    }
                }
                p = end;
            } else {
                break;
            }
        }
    }

    // 3. Explicit .package filename mentions (if present)
    let mut k = 0;
    while k + 10 < len {
        if data[k] == b'.'
            && data.len() >= k + 8
            && data[k + 1..k + 8].eq_ignore_ascii_case(b"package")
        {
            let mut start = k;
            while start > 0 && k - start < 48 {
                let b = data[start - 1];
                if b.is_ascii_alphanumeric() || matches!(b, b'_' | b'-' | b' ' | b'.') {
                    start -= 1;
                } else {
                    break;
                }
            }
            if k - start >= 3 {
                if let Ok(name) = std::str::from_utf8(&data[start..k + 8]) {
                    let trimmed = name.trim();
                    if trimmed.len() >= 11 && !trimmed.eq_ignore_ascii_case("TravelDB.package") {
                        let stem = trimmed
                            .strip_suffix(".package")
                            .or_else(|| trimmed.strip_suffix(".PACKAGE"))
                            .unwrap_or(trimmed);
                        collector.add(
                            stem.to_string(),
                            "package ref",
                            location,
                            trimmed.to_string(),
                        );
                    }
                }
            }
            k += 8;
            continue;
        }
        k += 1;
    }
}

fn dbpf_resource_label(type_id: u32) -> Option<(&'static str, &'static str)> {
    match type_id {
        0x073FAA07 => Some(("S3SA Script Assemblies", "script assembly")),
        0x319E4F1D => Some(("CC: OBJD Objects", "CC object")),
        0x02DC343F => Some(("CC: OBJK Object Keys", "CC object")),
        0x01661233 => Some(("CC: MODL 3D Models", "CC object")),
        0x034AEECB => Some(("CC: CASP Parts", "CC CAS part")),
        0x025ED6F4 => Some(("CC: SIMO Outfits", "CC outfit")),
        0x0333406C => Some(("XML Tuning Resources", "DBPF resource")),
        0x220557DA => Some(("STBL String Tables", "DBPF resource")),
        0x0604ABDA => Some(("WORLD Data", "DBPF resource")),
        0x00B2D882 => Some(("CC: DDS Textures", "CC texture")),
        _ => None,
    }
}

/// Extract readable custom object/CC asset names (e.g. `Sims3.Gameplay.Objects.<Custom>`, `afTop...`, `Creator_Obj`).
fn extract_cc_object_names(data: &[u8], location: &str, collector: &mut Sims3Collector) {
    let len = data.len();
    // 1. Third-party object class names (Sims3.Gameplay.Objects.* excluding huge generic prefixes)
    const OBJ_PREFIX: &[u8] = b"Sims3.Gameplay.Objects.";
    let mut p = 0;
    while p + OBJ_PREFIX.len() + 3 < len {
        if let Some(rel) = data[p..].windows(OBJ_PREFIX.len()).position(|w| w == OBJ_PREFIX) {
            let start = p + rel;
            let mut end = start + OBJ_PREFIX.len();
            while end < len && is_ascii_ident_byte(data[end]) && end - start < 96 {
                end += 1;
            }
            if end > start + OBJ_PREFIX.len() + 2 {
                if let Ok(full) = std::str::from_utf8(&data[start..end]) {
                    let rest = &full[OBJ_PREFIX.len()..];
                    let first_seg = rest.split('.').next().unwrap_or(rest);
                    if first_seg.len() >= 3
                        && !matches!(
                            first_seg,
                            "Beds"
                                | "CookingObjects"
                                | "Counters"
                                | "Decorations"
                                | "Door"
                                | "Electronics"
                                | "Environment"
                                | "Fishing"
                                | "FoodObjects"
                                | "Gardening"
                                | "HobbiesSkills"
                                | "Lighting"
                                | "Miscellaneous"
                                | "Plumbing"
                                | "Seating"
                                | "ShelvesStorage"
                                | "Spawners"
                                | "Tables"
                                | "Toys"
                                | "Vehicles"
                        )
                    {
                        collector.add(
                            format!("Object: {first_seg}"),
                            "CC object",
                            location,
                            full.to_string(),
                        );
                    }
                }
            }
            p = end;
        } else {
            break;
        }
    }
}

fn infer_sims3_user_folder(save_or_root: &Path) -> Option<PathBuf> {
    // Case 1: User selected `The Sims 3` folder directly (has `Saves/` or `Mods/` or `DCCache/`)
    if save_or_root.join("Saves").is_dir()
        || save_or_root.join("Mods").is_dir()
        || save_or_root.join("DCCache").is_dir()
    {
        return Some(save_or_root.to_path_buf());
    }
    // Case 2: User selected `.../The Sims 3/Saves/<name>.sims3`
    if let Some(parent) = save_or_root.parent() {
        let pname = parent.file_name().and_then(|s| s.to_str()).unwrap_or("");
        if pname.eq_ignore_ascii_case("saves") {
            if let Some(grand) = parent.parent() {
                if grand.join("Mods").is_dir() || grand.join("DCCache").is_dir() {
                    return Some(grand.to_path_buf());
                }
            }
        }
    }
    // Case 3: Fallback to standard Documents\Electronic Arts\The Sims 3
    if let Some(home) = std::env::var_os("USERPROFILE")
        .or_else(|| std::env::var_os("HOME"))
        .map(PathBuf::from)
    {
        for cand in [
            home.join("Documents").join("Electronic Arts").join("The Sims 3"),
            home.join("OneDrive")
                .join("Documents")
                .join("Electronic Arts")
                .join("The Sims 3"),
        ] {
            if cand.join("Mods").is_dir() || cand.join("DCCache").is_dir() {
                return Some(cand);
            }
        }
    }
    None
}

fn find_sims3_install_dir() -> Option<PathBuf> {
    let candidates = [
        r"C:\Program Files (x86)\Steam\steamapps\common\The Sims 3",
        r"C:\Program Files (x86)\Electronic Arts\The Sims 3",
        r"C:\Program Files\Electronic Arts\The Sims 3",
        r"C:\Program Files (x86)\Origin Games\The Sims 3",
        r"C:\Program Files\EA Games\The Sims 3",
        r"C:\Games\The Sims 3",
    ];
    for c in candidates {
        let p = PathBuf::from(c);
        if p.join("GameData").is_dir() || p.join("EP01").is_dir() {
            return Some(p);
        }
    }
    None
}

/// Fast index-only DBPF TGI reader (does not decompress or read entry payloads).
fn read_dbpf_index_tgis(path: &Path) -> Vec<(u32, u32, u32, u32)> {
    let Ok(mut file) = File::open(path) else {
        return Vec::new();
    };
    let mut hdr = [0u8; 96];
    if file.read_exact(&mut hdr).is_err() || &hdr[0..4] != b"DBPF" {
        return Vec::new();
    }
    let idx_count = u32::from_le_bytes([hdr[36], hdr[37], hdr[38], hdr[39]]) as usize;
    let idx_pos = u32::from_le_bytes([hdr[64], hdr[65], hdr[66], hdr[67]]) as u64;
    if idx_count == 0 || idx_count > 500_000 || idx_pos < 96 {
        return Vec::new();
    }
    if file.seek(SeekFrom::Start(idx_pos)).is_err() {
        return Vec::new();
    }
    let mut flags_buf = [0u8; 4];
    if file.read_exact(&mut flags_buf).is_err() {
        return Vec::new();
    }
    let flags = u32::from_le_bytes(flags_buf);
    let read_u32 = |f: &mut File| -> Option<u32> {
        let mut b = [0u8; 4];
        f.read_exact(&mut b).ok()?;
        Some(u32::from_le_bytes(b))
    };
    let const_type = if (flags & 1) != 0 { read_u32(&mut file) } else { None };
    let const_group = if (flags & 2) != 0 { read_u32(&mut file) } else { None };
    let const_inst_hi = if (flags & 4) != 0 { read_u32(&mut file) } else { None };

    let mut out = Vec::with_capacity(idx_count.min(32_768));
    for _ in 0..idx_count {
        let Some(t) = const_type.or_else(|| read_u32(&mut file)) else { break };
        let Some(g) = const_group.or_else(|| read_u32(&mut file)) else { break };
        let Some(h) = const_inst_hi.or_else(|| read_u32(&mut file)) else { break };
        let Some(l) = read_u32(&mut file) else { break };
        // Skip offset, size, mem_size, comp_flag (16 bytes)
        let mut skip = [0u8; 16];
        if file.read_exact(&mut skip).is_err() {
            break;
        }
        out.push((t, g, h, l));
    }
    out
}

fn collect_files_with_ext(dir: &Path, exts: &[&str], out: &mut Vec<PathBuf>) {
    let Ok(entries) = fs::read_dir(dir) else {
        return;
    };
    for ent in entries.flatten() {
        let p = ent.path();
        if p.is_dir() {
            collect_files_with_ext(&p, exts, out);
        } else if p.is_file() {
            let ext = p
                .extension()
                .and_then(|e| e.to_str())
                .map(|e| e.to_ascii_lowercase())
                .unwrap_or_default();
            if exts.contains(&ext.as_str()) {
                out.push(p);
            }
        }
    }
}

fn build_official_tgi_set(install_dir: &Path) -> HashSet<(u32, u32, u32, u32)> {
    let mut official = HashSet::new();
    let mut pkg_files = Vec::new();
    let gd = install_dir.join("GameData").join("Shared").join("Packages");
    if gd.is_dir() {
        collect_files_with_ext(&gd, &["package"], &mut pkg_files);
    }
    if let Ok(entries) = fs::read_dir(install_dir) {
        for ent in entries.flatten() {
            let name = ent.file_name().to_string_lossy().to_ascii_uppercase();
            if (name.starts_with("EP") || name.starts_with("SP")) && ent.path().is_dir() {
                let ep_gd = ent.path().join("GameData").join("Shared").join("Packages");
                if ep_gd.is_dir() {
                    collect_files_with_ext(&ep_gd, &["package"], &mut pkg_files);
                }
            }
        }
    }
    for fp in pkg_files {
        let fname = fp
            .file_name()
            .and_then(|s| s.to_str())
            .unwrap_or("")
            .to_ascii_lowercase();
        if fname.starts_with("fullbuild") || fname.starts_with("deltabuild") {
            for tgi in read_dbpf_index_tgis(&fp) {
                official.insert(tgi);
            }
        }
    }
    official
}

struct UserModIndex {
    tgi_to_pkg: HashMap<(u32, u32, u32, u32), String>,
    inst_to_pkg: HashMap<u64, String>,
    inst_bloom: Vec<u64>, // 1M-bit fast filter (128 KB) to reject non-matching bytes in O(1)
    package_count: usize,
    dbc_count: usize,
    ebc_count: usize,
    world_count: usize,
}

impl UserModIndex {
    #[inline]
    fn bloom_set(bloom: &mut [u64], v: u64) {
        let idx = (v as usize) & 0xF_FFFF;
        bloom[idx >> 6] |= 1u64 << (idx & 63);
    }

    #[inline]
    fn bloom_maybe(&self, v: u64) -> bool {
        let idx = (v as usize) & 0xF_FFFF;
        (self.inst_bloom[idx >> 6] & (1u64 << (idx & 63))) != 0
    }
}

fn is_placed_cc_type(type_id: u32) -> bool {
    matches!(
        type_id,
        0x319E4F1D | 0x02DC343F | 0x034AEECB | 0x025ED6F4
    )
}

fn build_user_mod_index(
    user_dir: &Path,
    official_tgis: &HashSet<(u32, u32, u32, u32)>,
) -> UserModIndex {
    let mut official_insts: HashSet<u64> = HashSet::with_capacity(official_tgis.len());
    for &(_, _, h, l) in official_tgis {
        official_insts.insert(((h as u64) << 32) | (l as u64));
    }

    let mut tgi_to_pkg: HashMap<(u32, u32, u32, u32), String> = HashMap::new();
    let mut inst_to_pkg: HashMap<u64, String> = HashMap::new();
    let mut inst_bloom: Vec<u64> = vec![0u64; 16_384];

    let mut record_entry = |tgi: (u32, u32, u32, u32), label: &str| {
        tgi_to_pkg.entry(tgi).or_insert_with(|| label.to_string());
        if is_placed_cc_type(tgi.0) && !official_tgis.contains(&tgi) {
            let inst = ((tgi.2 as u64) << 32) | (tgi.3 as u64);
            // Ignore trivial zero/small IDs that occur everywhere in binary files
            if inst > 0xFFFF_FFFF && !official_insts.contains(&inst) {
                UserModIndex::bloom_set(&mut inst_bloom, inst);
                inst_to_pkg.entry(inst).or_insert_with(|| label.to_string());
            }
        }
    };

    let mut pkg_files = Vec::new();
    let mods_dir = user_dir.join("Mods").join("Packages");
    if mods_dir.is_dir() {
        collect_files_with_ext(&mods_dir, &["package"], &mut pkg_files);
    }
    let package_count = pkg_files.len();
    for fp in pkg_files {
        let label = fp
            .strip_prefix(&mods_dir)
            .unwrap_or(&fp)
            .to_string_lossy()
            .replace('\\', "/");
        for tgi in read_dbpf_index_tgis(&fp) {
            record_entry(tgi, &label);
        }
    }

    let mut dcc_files = Vec::new();
    let dcc_dir = user_dir.join("DCCache");
    if dcc_dir.is_dir() {
        collect_files_with_ext(&dcc_dir, &["dbc", "ebc"], &mut dcc_files);
    }
    let mut dbc_count = 0usize;
    let mut ebc_count = 0usize;
    for fp in dcc_files {
        let ext = fp
            .extension()
            .and_then(|e| e.to_str())
            .map(|e| e.to_ascii_lowercase())
            .unwrap_or_default();
        if ext == "dbc" {
            dbc_count += 1;
        } else if ext == "ebc" {
            ebc_count += 1;
        }
        let fname = fp
            .file_name()
            .and_then(|s| s.to_str())
            .unwrap_or("DCCache")
            .to_string();
        let label = if ext == "ebc" {
            format!("Store ({fname})")
        } else {
            format!("Sims3Pack CC ({fname})")
        };
        for tgi in read_dbpf_index_tgis(&fp) {
            record_entry(tgi, &label);
        }
    }

    let mut world_files = Vec::new();
    let worlds_dir = user_dir.join("InstalledWorlds");
    if worlds_dir.is_dir() {
        collect_files_with_ext(&worlds_dir, &["world"], &mut world_files);
    }
    let world_count = world_files.len();

    UserModIndex {
        tgi_to_pkg,
        inst_to_pkg,
        inst_bloom,
        package_count,
        dbc_count,
        ebc_count,
        world_count,
    }
}

/// Fast bloom-filtered scan for placed CC object/CAS 64-bit Instance IDs inside lot/Sim payloads.
fn scan_placed_cc_instances(
    data: &[u8],
    location: &str,
    user_index: &UserModIndex,
    collector: &mut Sims3Collector,
) {
    if user_index.inst_to_pkg.is_empty() || data.len() < 8 {
        return;
    }
    let mut seen_insts: HashSet<u64> = HashSet::new();
    let len = data.len();
    let mut i = 0;
    while i + 8 <= len {
        let v = u64::from_le_bytes([
            data[i],
            data[i + 1],
            data[i + 2],
            data[i + 3],
            data[i + 4],
            data[i + 5],
            data[i + 6],
            data[i + 7],
        ]);
        if user_index.bloom_maybe(v) {
            if let Some(pkg) = user_index.inst_to_pkg.get(&v) {
                if seen_insts.insert(v) {
                    collector.add(
                        pkg.clone(),
                        "placed CC object",
                        location,
                        format!("0x{v:016X}"),
                    );
                }
            }
        }
        i += 4;
    }
}

fn resolve_save_dir(path: &Path) -> Option<PathBuf> {
    if path
        .file_name()
        .and_then(|s| s.to_str())
        .map(|s| s.to_ascii_lowercase().ends_with(".sims3"))
        .unwrap_or(false)
    {
        return Some(path.to_path_buf());
    }
    // If user selected `The Sims 3` folder, pick the most recently modified `.sims3` save in `Saves/`.
    let saves_dir = path.join("Saves");
    if saves_dir.is_dir() {
        let mut best: Option<(u64, PathBuf)> = None;
        if let Ok(entries) = fs::read_dir(&saves_dir) {
            for ent in entries.flatten() {
                let p = ent.path();
                let name = ent.file_name().to_string_lossy().to_ascii_lowercase();
                if p.is_dir() && name.ends_with(".sims3") && !name.ends_with(".backup") {
                    let mod_secs = fs::metadata(&p)
                        .and_then(|m| m.modified())
                        .ok()
                        .and_then(|t| t.duration_since(UNIX_EPOCH).ok())
                        .map(|d| d.as_secs())
                        .unwrap_or(0);
                    if best.as_ref().map(|(s, _)| mod_secs > *s).unwrap_or(true) {
                        best = Some((mod_secs, p));
                    }
                }
            }
        }
        return best.map(|(_, p)| p);
    }
    // Accept any folder containing an `.nhd` file
    if let Ok(entries) = fs::read_dir(path) {
        for ent in entries.flatten() {
            if ent.file_name().to_string_lossy().to_ascii_lowercase().ends_with(".nhd") {
                return Some(path.to_path_buf());
            }
        }
    }
    None
}

fn scan_dbpf_file(
    path: &Path,
    location: &str,
    official_tgis: &HashSet<(u32, u32, u32, u32)>,
    user_index: &UserModIndex,
    collector: &mut Sims3Collector,
) -> usize {
    let Ok(mut file) = File::open(path) else {
        return 0;
    };
    let mut hdr = [0u8; 96];
    if file.read_exact(&mut hdr).is_err() || &hdr[0..4] != b"DBPF" {
        return 0;
    }
    let idx_count = u32::from_le_bytes([hdr[36], hdr[37], hdr[38], hdr[39]]) as usize;
    let idx_pos = u32::from_le_bytes([hdr[64], hdr[65], hdr[66], hdr[67]]) as u64;
    if idx_count == 0 || idx_count > 200_000 || idx_pos < 96 {
        return 0;
    }
    if file.seek(SeekFrom::Start(idx_pos)).is_err() {
        return 0;
    }
    let mut flags_buf = [0u8; 4];
    if file.read_exact(&mut flags_buf).is_err() {
        return 0;
    }
    let flags = u32::from_le_bytes(flags_buf);
    let const_type = if (flags & 1) != 0 {
        let mut b = [0u8; 4];
        if file.read_exact(&mut b).is_err() {
            return 0;
        }
        Some(u32::from_le_bytes(b))
    } else {
        None
    };
    let const_group = if (flags & 2) != 0 {
        let mut b = [0u8; 4];
        if file.read_exact(&mut b).is_err() {
            return 0;
        }
        Some(u32::from_le_bytes(b))
    } else {
        None
    };
    let const_inst_hi = if (flags & 4) != 0 {
        let mut b = [0u8; 4];
        if file.read_exact(&mut b).is_err() {
            return 0;
        }
        Some(u32::from_le_bytes(b))
    } else {
        None
    };

    struct Entry {
        type_id: u32,
        group: u32,
        inst_hi: u32,
        inst_lo: u32,
        offset: u64,
        comp_size: usize,
        compressed: bool,
    }

    let mut entries = Vec::with_capacity(idx_count.min(16_384));
    let mut non_dlc_counts: HashMap<u32, usize> = HashMap::new();
    let mut non_dlc_samples: HashMap<u32, Vec<String>> = HashMap::new();
    let mut dword = [0u8; 4];
    let has_official_db = !official_tgis.is_empty();

    for _ in 0..idx_count {
        let read_u32 = |f: &mut File, buf: &mut [u8; 4]| -> Option<u32> {
            f.read_exact(buf).ok()?;
            Some(u32::from_le_bytes(*buf))
        };
        let type_id = match const_type {
            Some(t) => t,
            None => match read_u32(&mut file, &mut dword) {
                Some(v) => v,
                None => break,
            },
        };
        let group = match const_group {
            Some(g) => g,
            None => match read_u32(&mut file, &mut dword) {
                Some(v) => v,
                None => break,
            },
        };
        let inst_hi = match const_inst_hi {
            Some(h) => h,
            None => match read_u32(&mut file, &mut dword) {
                Some(v) => v,
                None => break,
            },
        };
        let inst_lo = match read_u32(&mut file, &mut dword) {
            Some(v) => v,
            None => break,
        };
        let offset = match read_u32(&mut file, &mut dword) {
            Some(v) => v as u64,
            None => break,
        };
        let size_raw = match read_u32(&mut file, &mut dword) {
            Some(v) => v,
            None => break,
        };
        let _mem_size = match read_u32(&mut file, &mut dword) {
            Some(v) => v,
            None => break,
        };
        let comp_flag = match read_u32(&mut file, &mut dword) {
            Some(v) => v,
            None => break,
        };
        let comp_size = (size_raw & 0x7FFF_FFFF) as usize;
        let compressed = (comp_flag & 0xFFFF) == 0xFFFF;
        let tgi = (type_id, group, inst_hi, inst_lo);

        // If matched to an installed user .package / .dbc / .ebc, attribute directly to that exact file!
        if let Some(pkg_label) = user_index.tgi_to_pkg.get(&tgi) {
            collector.add(
                pkg_label.clone(),
                "installed CC/mod",
                location,
                format!("0x{type_id:08X}:0x{group:08X}:0x{inst_hi:08X}{inst_lo:08X}"),
            );
        } else if !has_official_db || !official_tgis.contains(&tgi) {
            // Only count as non-DLC CC if it is not in Base Game / EP / SP FullBuild packages.
            if dbpf_resource_label(type_id).is_some() {
                *non_dlc_counts.entry(type_id).or_insert(0) += 1;
                let s = non_dlc_samples.entry(type_id).or_default();
                if s.len() < MAX_SAMPLES {
                    s.push(format!("0x{type_id:08X}:0x{group:08X}:0x{inst_hi:08X}{inst_lo:08X}"));
                }
            }
        }

        if comp_size > 0 && comp_size <= 16 * 1024 * 1024 {
            // Focus payload scanning on resource types that commonly contain mod/CC/script references
            if matches!(
                type_id,
                0x073FAA07 | 0x0333406C | 0x319E4F1D | 0x02DC343F | 0x01661233 | 0x034AEECB | 0x025ED6F4 | 0x220557DA | 0x0604ABDA | 0x00000000 | 0x00000001
            ) || compressed
            {
                entries.push(Entry {
                    type_id,
                    group,
                    inst_hi,
                    inst_lo,
                    offset,
                    comp_size,
                    compressed,
                });
            }
        }
    }

    // Record DBPF summary counts & sample TGI keys for non-DLC CC resource types
    for (tid, count) in non_dlc_counts {
        if let Some((bucket_name, source_lbl)) = dbpf_resource_label(tid) {
            let label = if has_official_db {
                bucket_name.to_string()
            } else {
                format!("{bucket_name} (unverified DLC)")
            };
            let samples = non_dlc_samples.remove(&tid).unwrap_or_default();
            let sample = samples
                .first()
                .cloned()
                .unwrap_or_else(|| format!("{count} entries (0x{tid:08X})"));
            collector.add(label.clone(), source_lbl, location, sample);
            for extra in samples.into_iter().skip(1) {
                collector.add(label.clone(), source_lbl, location, extra);
            }
            if count > MAX_SAMPLES {
                let entry_hits = collector.total_hits.entry(label.clone()).or_insert(0);
                *entry_hits += count.saturating_sub(MAX_SAMPLES);
                if let Some(ev_list) = collector.evidence.get_mut(&label) {
                    if let Some(ev) = ev_list
                        .iter_mut()
                        .find(|e| e.source == source_lbl && e.location == location)
                    {
                        ev.hit_count = count;
                    }
                }
            }
        }
    }

    // Read & scan individual DBPF entries (sorted by offset for fast sequential I/O)
    entries.sort_unstable_by_key(|e| e.offset);
    let mut raw_buf = Vec::with_capacity(64 * 1024);
    let mut seen_bytes = 0usize;
    let max_total_bytes = 96 * 1024 * 1024usize;

    for e in &entries {
        if seen_bytes > max_total_bytes {
            break;
        }
        if file.seek(SeekFrom::Start(e.offset)).is_err() {
            continue;
        }
        raw_buf.resize(e.comp_size, 0);
        if file.read_exact(&mut raw_buf).is_err() {
            continue;
        }
        seen_bytes += e.comp_size;
        if e.compressed {
            if let Some(decoded) = decompress_refpack(&raw_buf) {
                extract_script_mod_hits(&decoded, location, collector);
                extract_cc_object_names(&decoded, location, collector);
                scan_placed_cc_instances(&decoded, location, user_index, collector);
            } else {
                extract_script_mod_hits(&raw_buf, location, collector);
                extract_cc_object_names(&raw_buf, location, collector);
                scan_placed_cc_instances(&raw_buf, location, user_index, collector);
            }
        } else {
            extract_script_mod_hits(&raw_buf, location, collector);
            extract_cc_object_names(&raw_buf, location, collector);
            scan_placed_cc_instances(&raw_buf, location, user_index, collector);
        }
        let _ = (e.type_id, e.group, e.inst_hi, e.inst_lo);
    }

    // Also do a fast raw streaming pass on large containers (.nhd / TravelDB) so no NRaas / script mod / placed CC trace is ever missed
    if let Ok(len) = file.metadata().map(|m| m.len()) {
        if len <= 220 * 1024 * 1024 && file.seek(SeekFrom::Start(0)).is_ok() {
            let mut full = Vec::new();
            if file.read_to_end(&mut full).is_ok() {
                extract_script_mod_hits(&full, location, collector);
                extract_cc_object_names(&full, location, collector);
                scan_placed_cc_instances(&full, location, user_index, collector);
            }
        }
    }

    idx_count
}

fn infer_world_name(save_dir: &Path) -> String {
    if let Ok(entries) = fs::read_dir(save_dir) {
        for ent in entries.flatten() {
            let name = ent.file_name().to_string_lossy().to_string();
            if name.to_ascii_lowercase().ends_with(".nhd") {
                if let Some((world, _)) = name.rsplit_once("_0x") {
                    if !world.trim().is_empty() {
                        return world.trim().to_string();
                    }
                }
                return name.trim_end_matches(".nhd").to_string();
            }
        }
    }
    save_dir
        .file_name()
        .and_then(|s| s.to_str())
        .unwrap_or("Sims 3 Save")
        .trim_end_matches(".sims3")
        .to_string()
}

pub fn scan_sims3_path(
    path: &Path,
    on_progress: &(dyn Fn(ScanProgress) + Sync),
) -> Result<ScanResult, String> {
    if !path.is_dir() {
        return Err("Select a .sims3 save folder or your Documents\\Electronic Arts\\The Sims 3 folder.".into());
    }
    let started = Instant::now();
    let save_dir = resolve_save_dir(path)
        .ok_or_else(|| "No .sims3 save folder or .nhd file found in the selected folder.".to_string())?;
    let user_dir = infer_sims3_user_folder(path);
    let install_dir = find_sims3_install_dir();

    let folder_name = save_dir
        .file_name()
        .and_then(|s| s.to_str())
        .unwrap_or("save.sims3")
        .to_string();
    let world_name = infer_world_name(&save_dir);

    on_progress(ScanProgress {
        stage: "metadata".into(),
        message: "Indexing official Base Game/DLC packages to exclude vanilla assets...".into(),
        files_done: 0,
        files_total: 1,
        chunks_scanned: 0,
        elapsed_ms: started.elapsed().as_millis(),
    });
    let official_tgis = install_dir
        .as_deref()
        .map(build_official_tgi_set)
        .unwrap_or_default();

    let user_index = if let Some(ref udir) = user_dir {
        on_progress(ScanProgress {
            stage: "metadata".into(),
            message: "Indexing Mods/Packages and DCCache from The Sims 3 folder...".into(),
            files_done: 0,
            files_total: 1,
            chunks_scanned: 0,
            elapsed_ms: started.elapsed().as_millis(),
        });
        build_user_mod_index(udir, &official_tgis)
    } else {
        UserModIndex {
            tgi_to_pkg: HashMap::new(),
            inst_to_pkg: HashMap::new(),
            inst_bloom: vec![0u64; 16_384],
            package_count: 0,
            dbc_count: 0,
            ebc_count: 0,
            world_count: 0,
        }
    };

    let mut dbpf_files: Vec<(PathBuf, String)> = Vec::new();
    if let Ok(entries) = fs::read_dir(&save_dir) {
        for ent in entries.flatten() {
            let p = ent.path();
            if !p.is_file() {
                continue;
            }
            let name = ent.file_name().to_string_lossy().to_string();
            let low = name.to_ascii_lowercase();
            if low.ends_with(".nhd") || low.ends_with(".package") || low == "meta.data" {
                dbpf_files.push((p, name));
            }
        }
    }
    dbpf_files.sort_by(|a, b| a.1.cmp(&b.1));

    let total_files = dbpf_files.len();
    on_progress(ScanProgress {
        stage: "metadata".into(),
        message: format!("Scanning {world_name} ({total_files} DBPF files)..."),
        files_done: 0,
        files_total: total_files,
        chunks_scanned: 0,
        elapsed_ms: started.elapsed().as_millis(),
    });

    let mut collector = Sims3Collector::default();
    let mut total_entries = 0usize;

    for (idx, (fp, name)) in dbpf_files.iter().enumerate() {
        on_progress(ScanProgress {
            stage: "deep_mca".into(),
            message: format!("Parsing {name} ({}/{total_files})...", idx + 1),
            files_done: idx,
            files_total: total_files,
            chunks_scanned: total_entries,
            elapsed_ms: started.elapsed().as_millis(),
        });
        total_entries += scan_dbpf_file(fp, name, &official_tgis, &user_index, &mut collector);
    }

    // Record custom world as a detected entry so users immediately see it
    collector.add(
        format!("World: {world_name}"),
        "world file",
        &folder_name,
        format!("{world_name} (.nhd)"),
    );

    let mut sibling_folders = Vec::new();
    if user_dir.is_some() {
        sibling_folders.push(format!(
            "Sims 3 folder ({} .package, {} .dbc, {} .ebc, {} .world)",
            user_index.package_count, user_index.dbc_count, user_index.ebc_count, user_index.world_count
        ));
    }
    let mut warnings = Vec::new();
    if user_dir.is_none() {
        warnings.push("Missing Documents\\Electronic Arts\\The Sims 3 folder (CC filenames unavailable)".into());
    }
    if install_dir.is_none() {
        warnings.push("Sims 3 game install not found (Base Game/DLC TGIs not excluded)".into());
    }

    let mut mods: Vec<DetectedMod> = collector
        .evidence
        .into_iter()
        .map(|(id, mut evidence)| {
            evidence.sort_by(|a, b| b.hit_count.cmp(&a.hit_count));
            evidence.truncate(MAX_EVIDENCE_PER_MOD);
            let total_hits = collector
                .total_hits
                .get(&id)
                .copied()
                .unwrap_or_else(|| evidence.iter().map(|e| e.hit_count).sum());
            let is_unmatched_cc = id.starts_with("CC: ") || id.contains("(unverified DLC)");
            DetectedMod {
                id,
                detected_version: None,
                bucket: if is_unmatched_cc && user_dir.is_some() && !official_tgis.is_empty() {
                    ModBucket::HistoricalRemoved
                } else {
                    ModBucket::Active
                },
                is_client_only: false,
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

    let metadata = ScanMetadata {
        level_name: world_name.clone(),
        folder_name,
        mc_version: "The Sims 3".into(),
        data_version: 3,
        loader: "sims3".into(),
        dimensions: vec![world_name],
        total_mca_files: total_files,
        total_chunks_scanned: total_entries,
        total_block_entities_scanned: official_tgis.len(),
        sibling_folders,
        skipped_binary_caches: warnings,
        elapsed_ms: started.elapsed().as_millis(),
    };

    on_progress(ScanProgress {
        stage: "complete".into(),
        message: format!(
            "Scanned {total_entries} DBPF entries · {} mods/CC found (excluded {} official DLC TGIs)",
            mods.len(),
            official_tgis.len()
        ),
        files_done: total_files,
        files_total: total_files,
        chunks_scanned: total_entries,
        elapsed_ms: metadata.elapsed_ms,
    });

    Ok(ScanResult { metadata, mods })
}

pub fn discover_sims3_saves() -> Vec<DetectedSave> {
    let mut out = Vec::new();
    let mut seen = HashSet::new();
    let mut roots = Vec::new();

    if let Some(home) = std::env::var_os("USERPROFILE")
        .or_else(|| std::env::var_os("HOME"))
        .map(PathBuf::from)
    {
        roots.push(home.join("Documents").join("Electronic Arts").join("The Sims 3").join("Saves"));
        roots.push(home.join("OneDrive").join("Documents").join("Electronic Arts").join("The Sims 3").join("Saves"));
    }

    for root in roots {
        let Ok(entries) = fs::read_dir(&root) else {
            continue;
        };
        for ent in entries.flatten() {
            let p = ent.path();
            if !p.is_dir() {
                continue;
            }
            let folder_name = ent.file_name().to_string_lossy().to_string();
            if !folder_name.to_ascii_lowercase().ends_with(".sims3") {
                continue;
            }
            let canon = fs::canonicalize(&p).unwrap_or_else(|_| p.clone());
            if !seen.insert(canon) {
                continue;
            }
            let level_name = infer_world_name(&p);
            let modified_secs = fs::metadata(&p)
                .and_then(|m| m.modified())
                .ok()
                .and_then(|t| t.duration_since(UNIX_EPOCH).ok())
                .map(|d| d.as_secs())
                .unwrap_or(0);
            out.push(DetectedSave {
                path: p,
                level_name,
                folder_name,
                mc_version: "Sims 3".into(),
                launcher: "The Sims 3".into(),
                modified_secs,
            });
        }
    }

    out.sort_by(|a, b| b.modified_secs.cmp(&a.modified_secs));
    out
}
