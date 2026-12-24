use flate2::read::{GzDecoder, ZlibDecoder};
use rayon::prelude::*;
use serde::Serialize;
use std::collections::{BTreeMap, BTreeSet};
use std::env;
use std::fs::File;
use std::io::{self, Read, Seek, SeekFrom, Write};
use std::path::{Path, PathBuf};
use std::time::Instant;
use walkdir::WalkDir;

#[derive(Serialize)]
struct ProgressEvent<'a> {
    event: &'a str,
    stage: &'a str,
    message: &'a str,
    files_done: usize,
    files_total: usize,
    elapsed_ms: u128,
}

#[derive(Serialize)]
struct EvidenceRecord {
    source: String,
    location: String,
    hit_count: usize,
    samples: Vec<String>,
}

#[derive(Serialize)]
struct DetectedMod {
    id: String,
    bucket: String,
    total_hits: usize,
    evidence: Vec<EvidenceRecord>,
}

#[derive(Serialize)]
struct ScanMetadata {
    level_name: String,
    mc_version: String,
    data_version: i64,
    loader: String,
    dimensions: Vec<String>,
    total_mca_files: usize,
    elapsed_ms: u128,
}

#[derive(Serialize)]
struct ScanOutput {
    event: &'static str,
    metadata: ScanMetadata,
    mods: Vec<DetectedMod>,
}

fn emit_json<T: Serialize>(value: &T) {
    if let Ok(line) = serde_json::to_string(value) {
        let mut out = io::stdout().lock();
        let _ = writeln!(out, "{line}");
        let _ = out.flush();
    }
}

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
            | "c"
            | "builtin"
            | "mod"
            | "http"
            | "https"
            | "file"
            | "java"
            | "sun"
            | "org"
            | "com"
            | "net"
    )
}

fn collect_nbt_strings(value: &fastnbt::Value, out: &mut Vec<String>) {
    match value {
        fastnbt::Value::String(s) => {
            if let Some((ns, _)) = s.split_once(':') {
                let ns_low = ns.to_ascii_lowercase();
                if !is_ignored_ns(&ns_low) {
                    out.push(s.to_ascii_lowercase());
                }
            }
        }
        fastnbt::Value::List(items) => {
            for item in items {
                collect_nbt_strings(item, out);
            }
        }
        fastnbt::Value::Compound(map) => {
            for (k, v) in map {
                // Skip packed chunk numeric arrays for speed & zero false positives
                if matches!(k.as_str(), "data" | "Data" | "Heightmaps" | "BlockLight" | "SkyLight")
                {
                    if matches!(
                        v,
                        fastnbt::Value::LongArray(_)
                            | fastnbt::Value::ByteArray(_)
                            | fastnbt::Value::IntArray(_)
                    ) {
                        continue;
                    }
                }
                if let Some((ns, _)) = k.split_once(':') {
                    let ns_low = ns.to_ascii_lowercase();
                    if !is_ignored_ns(&ns_low) {
                        out.push(k.to_ascii_lowercase());
                    }
                }
                collect_nbt_strings(v, out);
            }
        }
        _ => {}
    }
}

/// Stream-scan a single .mca file with constant low memory by seeking directly to populated chunk sectors.
fn scan_mca_file(path: &Path) -> Vec<(String, String)> {
    let Ok(mut file) = File::open(path) else {
        return Vec::new();
    };
    let mut header = [0u8; 4096];
    if file.read_exact(&mut header).is_err() {
        return Vec::new();
    }

    let fname = path
        .file_name()
        .and_then(|s| s.to_str())
        .unwrap_or("region.mca")
        .to_string();

    let mut hits = Vec::new();
    let mut comp_buf = Vec::with_capacity(16 * 1024);
    let mut raw_buf = Vec::with_capacity(64 * 1024);
    let mut len_hdr = [0u8; 5];

    for i in 0..1024 {
        let entry = u32::from_be_bytes([
            header[i * 4],
            header[i * 4 + 1],
            header[i * 4 + 2],
            header[i * 4 + 3],
        ]);
        let sector_offset = (entry >> 8) as u64;
        let sector_count = entry & 0xff;
        if sector_offset == 0 || sector_count == 0 {
            continue;
        }
        if file.seek(SeekFrom::Start(sector_offset * 4096)).is_err() {
            continue;
        }
        if file.read_exact(&mut len_hdr).is_err() {
            continue;
        }
        let len = u32::from_be_bytes([len_hdr[0], len_hdr[1], len_hdr[2], len_hdr[3]]) as usize;
        if len <= 1 || len > 16 * 1024 * 1024 {
            continue;
        }
        let comp_type = len_hdr[4];
        comp_buf.resize(len - 1, 0);
        if file.read_exact(&mut comp_buf).is_err() {
            continue;
        }
        raw_buf.clear();
        let ok = match comp_type {
            1 => GzDecoder::new(&comp_buf[..]).read_to_end(&mut raw_buf).is_ok(),
            2 => ZlibDecoder::new(&comp_buf[..]).read_to_end(&mut raw_buf).is_ok(),
            3 => {
                raw_buf.extend_from_slice(&comp_buf);
                true
            }
            _ => false,
        };
        if !ok {
            continue;
        }
        if let Ok(val) = fastnbt::from_bytes::<fastnbt::Value>(&raw_buf) {
            let mut found = Vec::new();
            collect_nbt_strings(&val, &mut found);
            for id in found {
                hits.push((id, fname.clone()));
            }
        }
    }
    hits
}

fn main() {
    let args: Vec<String> = env::args().collect();
    if args.len() < 2 {
        eprintln!("Usage: indexa-engine <save-folder-path>");
        std::process::exit(1);
    }
    let root = PathBuf::from(&args[1]);
    let started = Instant::now();

    let mca_files: Vec<PathBuf> = WalkDir::new(&root)
        .into_iter()
        .filter_map(Result::ok)
        .map(|e| e.into_path())
        .filter(|p| {
            let ext = p.extension().and_then(|s| s.to_str());
            ext == Some("mca")
        })
        .collect();

    emit_json(&ProgressEvent {
        event: "progress",
        stage: "deep_mca",
        message: "Scanning .mca region files in parallel (low-RAM streaming)",
        files_done: 0,
        files_total: mca_files.len(),
        elapsed_ms: started.elapsed().as_millis(),
    });

    let mut level_name = String::from("Unknown World");
    let mut mc_version = String::from("Unknown");
    let mut data_version = 0i64;
    let mut loader = String::from("unknown");
    let mut active_mods = BTreeSet::new();

    if let Ok(file) = File::open(root.join("level.dat")) {
        let mut raw = Vec::new();
        if GzDecoder::new(file).read_to_end(&mut raw).is_ok() {
            if let Ok(fastnbt::Value::Compound(root_map)) =
                fastnbt::from_bytes::<fastnbt::Value>(&raw)
            {
                if let Some(fastnbt::Value::Compound(data)) = root_map.get("Data") {
                    if let Some(fastnbt::Value::String(name)) = data.get("LevelName") {
                        level_name = name.clone();
                    }
                    if let Some(fastnbt::Value::Int(dv)) = data.get("DataVersion") {
                        data_version = *dv as i64;
                    }
                    if let Some(fastnbt::Value::Compound(ver)) = data.get("Version") {
                        if let Some(fastnbt::Value::String(vn)) = ver.get("Name") {
                            mc_version = vn.clone();
                        }
                    }
                    if let Some(fastnbt::Value::List(brands)) = data.get("ServerBrands") {
                        for b in brands {
                            if let fastnbt::Value::String(s) = b {
                                let low = s.to_ascii_lowercase();
                                if low.contains("neoforge") {
                                    loader = "neoforge".into();
                                } else if low.contains("forge") {
                                    loader = "forge".into();
                                } else if low.contains("quilt") {
                                    loader = "quilt".into();
                                } else if low.contains("fabric") {
                                    loader = "fabric".into();
                                } else if low.contains("vanilla") {
                                    loader = "vanilla".into();
                                }
                            }
                        }
                    }
                }
                if let Some(fastnbt::Value::Compound(fml)) = root_map.get("fml") {
                    if let Some(fastnbt::Value::List(list)) = fml.get("LoadingModList") {
                        for item in list {
                            if let fastnbt::Value::Compound(entry) = item {
                                if let Some(fastnbt::Value::String(id)) = entry.get("ModId") {
                                    active_mods.insert(id.to_ascii_lowercase());
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    let results: Vec<(String, String)> = mca_files
        .par_iter()
        .flat_map(|p| scan_mca_file(p))
        .collect();

    let mut counts: BTreeMap<String, (usize, BTreeSet<String>, Vec<String>)> = BTreeMap::new();
    for mod_id in &active_mods {
        counts
            .entry(mod_id.clone())
            .or_insert_with(|| (1, BTreeSet::new(), Vec::new()));
    }
    for (full_id, loc) in results {
        if let Some((ns, _)) = full_id.split_once(':') {
            let entry = counts
                .entry(ns.to_string())
                .or_insert_with(|| (0, BTreeSet::new(), Vec::new()));
            entry.0 += 1;
            entry.1.insert(loc);
            if entry.2.len() < 8 && !entry.2.contains(&full_id) {
                entry.2.push(full_id);
            }
        }
    }

    let has_fml = !active_mods.is_empty();
    let mods: Vec<DetectedMod> = counts
        .into_iter()
        .map(|(id, (hits, locs, samples))| DetectedMod {
            bucket: if has_fml {
                if active_mods.contains(&id) {
                    "active".into()
                } else {
                    "historical_removed".into()
                }
            } else {
                "active".into()
            },
            id,
            total_hits: hits,
            evidence: vec![EvidenceRecord {
                source: "region_block_palette".into(),
                location: locs.into_iter().next().unwrap_or_else(|| "level.dat".into()),
                hit_count: hits,
                samples,
            }],
        })
        .collect();

    emit_json(&ScanOutput {
        event: "result",
        metadata: ScanMetadata {
            level_name,
            mc_version,
            data_version,
            loader,
            dimensions: vec!["minecraft:overworld".into()],
            total_mca_files: mca_files.len(),
            elapsed_ms: started.elapsed().as_millis(),
        },
        mods,
    });
}
