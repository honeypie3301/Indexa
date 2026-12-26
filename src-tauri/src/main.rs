#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

#[path = "../../rust/src/nbt.rs"]
mod nbt;
#[path = "../../rust/src/scanner.rs"]
mod scanner;
#[path = "../../rust/src/sims3_scanner.rs"]
mod sims3_scanner;

use serde::Serialize;
use std::path::PathBuf;
use tauri::{Emitter, Manager, PhysicalPosition, PhysicalSize, WindowEvent};

#[cfg(windows)]
fn trim_process_memory() {
    extern "system" {
        fn GetCurrentProcess() -> isize;
        fn GetProcessHeap() -> isize;
        fn HeapCompact(h_heap: isize, dw_flags: u32) -> usize;
        fn SetProcessWorkingSetSize(
            h_process: isize,
            dw_minimum_working_set_size: usize,
            dw_maximum_working_set_size: usize,
        ) -> i32;
    }
    unsafe {
        let heap = GetProcessHeap();
        if heap != 0 {
            let _ = HeapCompact(heap, 0);
        }
        let proc = GetCurrentProcess();
        let _ = SetProcessWorkingSetSize(proc, usize::MAX, usize::MAX);
    }
}

#[cfg(not(windows))]
fn trim_process_memory() {}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct JsEvidenceRecord {
    source: &'static str,
    location: String,
    hit_count: usize,
    samples: Vec<String>,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct JsDetectedMod {
    id: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    detected_version: Option<String>,
    bucket: &'static str,
    total_hits: usize,
    evidence: Vec<JsEvidenceRecord>,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct JsScanMetadata {
    level_name: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    folder_name: Option<String>,
    mc_version: String,
    data_version: i64,
    loader: String,
    dimensions: Vec<String>,
    total_mca_files: usize,
    total_chunks_scanned: usize,
    total_block_entities_scanned: usize,
    elapsed_ms: u64,
    skipped_binary_caches: Vec<String>,
    sibling_folders: Vec<String>,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct JsScanResult {
    metadata: JsScanMetadata,
    mods: Vec<JsDetectedMod>,
}

#[derive(Clone, Serialize)]
#[serde(rename_all = "camelCase")]
struct JsScanProgress {
    stage: String,
    message: String,
    files_done: usize,
    files_total: usize,
    chunks_scanned: usize,
    block_entities_scanned: usize,
    elapsed_ms: u64,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct JsDetectedSave {
    path: String,
    level_name: String,
    folder_name: String,
    mc_version: String,
    launcher: String,
    modified_secs: u64,
}

fn map_source(raw: &str) -> &'static str {
    match raw {
        "level.dat mod list" => "level_dat_modlist",
        "level.dat registries" => "level_dat_modlist",
        "level.dat datapacks" | "level.dat datapacks (disabled)" => "level_dat_datapacks",
        "level.dat worldgen" => "level_dat_worldgen",
        "level.dat gamerules" => "level_dat_gamerules",
        "datapacks/" => "datapacks_folder",
        "advancements/" => "advancements",
        "stats/" => "stats",
        "playerdata/" => "playerdata",
        "data/*.dat" | "mod folder NBT" | "mod folder data" => "global_data_dat",
        "serverconfig/" => "serverconfig",
        "dimensions/" => "dimension_folder",
        "sibling folder" => "sibling_mod_folder",
        "block palette" => "region_block_palette",
        "biome palette" => "region_biome_palette",
        "structures" => "region_structure",
        "scheduled ticks" => "region_tick",
        "container NBT" => "block_entity_container",
        "chunk attachments" => "block_entity_component",
        "entities/" => "entity_data",
        "poi/" => "poi_data",
        "script mod" | "script assembly" | "DBPF resource" | "package ref" | "world file" | "CC object" | "CC CAS part" | "CC outfit" | "CC texture" | "installed CC/mod" | "placed CC object" => "global_data_dat",
        _ => "global_data_dat",
    }
}

fn map_bucket(b: scanner::ModBucket) -> &'static str {
    match b {
        scanner::ModBucket::Active => "active",
        scanner::ModBucket::HistoricalRemoved => "historical_removed",
        scanner::ModBucket::RequiredDependency => "required_dependency",
        scanner::ModBucket::Unresolved => "unresolved",
    }
}

fn to_js_result(res: scanner::ScanResult) -> JsScanResult {
    let m = res.metadata;
    let folder_name = if m.folder_name.is_empty() {
        None
    } else {
        Some(m.folder_name)
    };
    let loader = match m.loader.as_str() {
        "neoforge" | "forge" | "fabric" | "quilt" | "vanilla" | "sims3" => m.loader,
        _ => "unknown".to_string(),
    };
    JsScanResult {
        metadata: JsScanMetadata {
            level_name: m.level_name,
            folder_name,
            mc_version: m.mc_version,
            data_version: m.data_version,
            loader,
            dimensions: m.dimensions,
            total_mca_files: m.total_mca_files,
            total_chunks_scanned: m.total_chunks_scanned,
            total_block_entities_scanned: m.total_block_entities_scanned,
            elapsed_ms: m.elapsed_ms as u64,
            skipped_binary_caches: m.skipped_binary_caches,
            sibling_folders: m.sibling_folders,
        },
        mods: res
            .mods
            .into_iter()
            .map(|dm| JsDetectedMod {
                id: dm.id,
                detected_version: dm.detected_version,
                bucket: map_bucket(dm.bucket),
                total_hits: dm.total_hits,
                evidence: dm
                    .evidence
                    .into_iter()
                    .map(|ev| JsEvidenceRecord {
                        source: map_source(&ev.source),
                        location: ev.location,
                        hit_count: ev.hit_count,
                        samples: ev.samples,
                    })
                    .collect(),
            })
            .collect(),
    }
}

fn run_native_scan(window: tauri::Window, path: PathBuf) -> Result<JsScanResult, String> {
    let res = scanner::scan_path(&path, &|p| {
        let _ = window.emit(
            "scan-progress",
            JsScanProgress {
                stage: p.stage,
                message: p.message,
                files_done: p.files_done,
                files_total: p.files_total,
                chunks_scanned: p.chunks_scanned,
                block_entities_scanned: 0,
                elapsed_ms: p.elapsed_ms as u64,
            },
        );
    });
    trim_process_memory();
    res.map(to_js_result)
}

#[tauri::command]
async fn pick_and_scan_save(window: tauri::Window) -> Result<Option<JsScanResult>, String> {
    let picked = tauri::async_runtime::spawn_blocking(|| rfd::FileDialog::new().pick_folder())
        .await
        .map_err(|e| format!("Dialog error: {e}"))?;
    let Some(path) = picked else {
        return Ok(None);
    };
    let result = tauri::async_runtime::spawn_blocking(move || run_native_scan(window, path))
        .await
        .map_err(|e| format!("Scan task failed: {e}"))??;
    Ok(Some(result))
}

#[tauri::command]
async fn pick_and_scan_zip(window: tauri::Window) -> Result<Option<JsScanResult>, String> {
    let picked = tauri::async_runtime::spawn_blocking(|| {
        rfd::FileDialog::new()
            .add_filter("Minecraft World Archive", &["zip"])
            .pick_file()
    })
    .await
    .map_err(|e| format!("Dialog error: {e}"))?;
    let Some(path) = picked else {
        return Ok(None);
    };
    let result = tauri::async_runtime::spawn_blocking(move || run_native_scan(window, path))
        .await
        .map_err(|e| format!("Scan task failed: {e}"))??;
    Ok(Some(result))
}

#[tauri::command]
async fn scan_native_path(window: tauri::Window, path: String) -> Result<JsScanResult, String> {
    let pb = PathBuf::from(path);
    tauri::async_runtime::spawn_blocking(move || run_native_scan(window, pb))
        .await
        .map_err(|e| format!("Scan task failed: {e}"))?
}

#[tauri::command]
async fn discover_native_saves() -> Result<Vec<JsDetectedSave>, String> {
    let saves = tauri::async_runtime::spawn_blocking(|| scanner::discover_launcher_saves(&[]))
        .await
        .map_err(|e| format!("Discovery failed: {e}"))?;
    Ok(saves
        .into_iter()
        .map(|s| JsDetectedSave {
            path: s.path.to_string_lossy().into_owned(),
            level_name: s.level_name,
            folder_name: s.folder_name,
            mc_version: s.mc_version,
            launcher: s.launcher,
            modified_secs: s.modified_secs,
        })
        .collect())
}

fn run_sims3_scan(window: tauri::Window, path: PathBuf) -> Result<JsScanResult, String> {
    let res = sims3_scanner::scan_sims3_path(&path, &|p| {
        let _ = window.emit(
            "scan-progress",
            JsScanProgress {
                stage: p.stage,
                message: p.message,
                files_done: p.files_done,
                files_total: p.files_total,
                chunks_scanned: p.chunks_scanned,
                block_entities_scanned: 0,
                elapsed_ms: p.elapsed_ms as u64,
            },
        );
    });
    trim_process_memory();
    res.map(to_js_result)
}

#[tauri::command]
async fn pick_and_scan_sims3_save(window: tauri::Window) -> Result<Option<JsScanResult>, String> {
    let picked = tauri::async_runtime::spawn_blocking(|| rfd::FileDialog::new().pick_folder())
        .await
        .map_err(|e| format!("Dialog error: {e}"))?;
    let Some(path) = picked else {
        return Ok(None);
    };
    let result = tauri::async_runtime::spawn_blocking(move || run_sims3_scan(window, path))
        .await
        .map_err(|e| format!("Sims 3 scan task failed: {e}"))??;
    Ok(Some(result))
}

#[tauri::command]
async fn scan_sims3_path_cmd(window: tauri::Window, path: String) -> Result<JsScanResult, String> {
    let pb = PathBuf::from(path);
    tauri::async_runtime::spawn_blocking(move || run_sims3_scan(window, pb))
        .await
        .map_err(|e| format!("Sims 3 scan task failed: {e}"))?
}

#[tauri::command]
async fn discover_sims3_saves_cmd() -> Result<Vec<JsDetectedSave>, String> {
    let saves = tauri::async_runtime::spawn_blocking(sims3_scanner::discover_sims3_saves)
        .await
        .map_err(|e| format!("Sims 3 discovery failed: {e}"))?;
    Ok(saves
        .into_iter()
        .map(|s| JsDetectedSave {
            path: s.path.to_string_lossy().into_owned(),
            level_name: s.level_name,
            folder_name: s.folder_name,
            mc_version: s.mc_version,
            launcher: s.launcher,
            modified_secs: s.modified_secs,
        })
        .collect())
}

#[tauri::command]
fn trim_memory() {
    trim_process_memory();
}

#[tauri::command]
fn open_external_url(url: String) -> Result<(), String> {
    let trimmed = url.trim();
    if !trimmed.starts_with("https://") && !trimmed.starts_with("http://") {
        return Err("Only http/https URLs are allowed.".into());
    }
    open::that(trimmed).map_err(|e| format!("Could not open URL: {e}"))
}

#[tauri::command]
async fn curseforge_search(
    api_key: String,
    query: String,
    mc_version: Option<String>,
    mod_loader_type: Option<u32>,
) -> Result<serde_json::Value, String> {
    let key = api_key.trim().trim_matches('"').trim_matches('\'').to_string();
    if key.is_empty() {
        return Err("CurseForge API key is empty.".into());
    }
    tauri::async_runtime::spawn_blocking(move || {
        let mut req = ureq::get("https://api.curseforge.com/v1/mods/search")
            .set("x-api-key", &key)
            .set("Accept", "application/json")
            .query("gameId", "432")
            .query("classId", "6")
            .query("searchFilter", &query)
            .query("pageSize", "8");
        if let Some(ref v) = mc_version {
            if !v.is_empty() && v != "Unknown" {
                req = req.query("gameVersion", v);
            }
        }
        if let Some(loader) = mod_loader_type {
            req = req.query("modLoaderType", &loader.to_string());
        }
        let resp = req
            .call()
            .map_err(|e| format!("CurseForge request failed: {e}"))?;
        let json: serde_json::Value = resp
            .into_json()
            .map_err(|e| format!("CurseForge JSON decode failed: {e}"))?;
        Ok(json)
    })
    .await
    .map_err(|e| format!("CurseForge task failed: {e}"))?
}

#[cfg(windows)]
fn fit_window_to_work_area(window: &tauri::WebviewWindow) {
    #[repr(C)]
    struct Rect {
        left: i32,
        top: i32,
        right: i32,
        bottom: i32,
    }
    extern "system" {
        fn SystemParametersInfoW(
            ui_action: u32,
            ui_param: u32,
            pv_param: *mut Rect,
            f_win_ini: u32,
        ) -> i32;
    }
    const SPI_GETWORKAREA: u32 = 0x0030;
    let mut wa = Rect {
        left: 0,
        top: 0,
        right: 0,
        bottom: 0,
    };
    let ok = unsafe { SystemParametersInfoW(SPI_GETWORKAREA, 0, &mut wa, 0) } != 0;
    if !ok {
        return;
    }
    let wa_w = (wa.right - wa.left).max(400);
    let wa_h = (wa.bottom - wa.top).max(300);
    let scale = window.scale_factor().unwrap_or(1.0);
    let pad = (16.0 * scale).round() as i32;
    let max_w = (wa_w - pad).max(400);
    let max_h = (wa_h - pad).max(300);

    let desired_w = (1280.0 * scale).round() as i32;
    let desired_h = (800.0 * scale).round() as i32;
    let cur = window.outer_size().ok();
    let cur_w = cur.map(|s| s.width as i32).unwrap_or(desired_w);
    let cur_h = cur.map(|s| s.height as i32).unwrap_or(desired_h);

    let target_w = cur_w.min(max_w).max(1);
    let target_h = cur_h.min(max_h).max(1);

    let _ = window.set_size(PhysicalSize::new(target_w as u32, target_h as u32));
    let x = wa.left + ((wa_w - target_w) / 2).max(0);
    let y = wa.top + ((wa_h - target_h) / 2).max(0);
    let _ = window.set_position(PhysicalPosition::new(x, y));
}

#[cfg(not(windows))]
fn fit_window_to_work_area(_window: &tauri::WebviewWindow) {}

fn main() {
    tauri::Builder::default()
        .setup(|app| {
            if let Some(window) = app.get_webview_window("main") {
                fit_window_to_work_area(&window);
            }
            Ok(())
        })
        .invoke_handler(tauri::generate_handler![
            pick_and_scan_save,
            pick_and_scan_zip,
            scan_native_path,
            discover_native_saves,
            pick_and_scan_sims3_save,
            scan_sims3_path_cmd,
            discover_sims3_saves_cmd,
            trim_memory,
            curseforge_search,
            open_external_url,
        ])
        .on_window_event(|_window, event| {
            if let WindowEvent::Focused(false) = event {
                trim_process_memory();
            }
        })
        .run(tauri::generate_context!())
        .expect("error while running Indexa desktop application");
}
