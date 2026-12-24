#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

mod gui;
mod nbt;
mod resolver;
mod scanner;

use std::path::PathBuf;
use std::sync::Arc;

#[cfg(windows)]
fn attach_parent_console() {
    extern "system" {
        fn AttachConsole(dw_process_id: u32) -> i32;
    }
    unsafe {
        let _ = AttachConsole(u32::MAX);
    }
}

#[cfg(windows)]
pub fn trim_process_memory() {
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
pub fn trim_process_memory() {}

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let want_json = args.iter().any(|a| a == "--json");
    let want_md = args.iter().any(|a| a == "--md");
    let want_cli = args.iter().any(|a| a == "--cli") || want_json || want_md;
    let first_path = args.iter().find(|a| !a.starts_with("--")).map(PathBuf::from);

    if want_cli {
        if let Some(path) = first_path {
            #[cfg(windows)]
            attach_parent_console();
            match scanner::scan_path(&path, &|_| {}) {
                Ok(result) => {
                    let mods: Vec<resolver::ResolvedMod> = result
                        .mods
                        .into_iter()
                        .map(resolver::ResolvedMod::from_detected)
                        .collect();
                    if want_json {
                        if let Ok(text) = resolver::build_json_report(&result.metadata, &mods) {
                            println!("{text}");
                        }
                    } else if want_md {
                        println!("{}", resolver::build_markdown_report(&result.metadata, &mods));
                    } else {
                        println!(
                            "{} | MC {} ({}) | {} mods | {} chunks | {}ms",
                            result.metadata.level_name,
                            result.metadata.mc_version,
                            result.metadata.loader,
                            mods.len(),
                            result.metadata.total_chunks_scanned,
                            result.metadata.elapsed_ms
                        );
                        for m in &mods {
                            println!("  [{}] {} ({} hits)", m.bucket.short_label(), m.id, m.total_hits);
                        }
                    }
                    return;
                }
                Err(e) => {
                    eprintln!("Error: {e}");
                    std::process::exit(1);
                }
            }
        }
    }

    let icon = Arc::new(eframe::egui::IconData {
        rgba: include_bytes!("../assets/icon_64.rgba").to_vec(),
        width: 64,
        height: 64,
    });

    let options = eframe::NativeOptions {
        renderer: eframe::Renderer::Glow,
        depth_buffer: 0,
        stencil_buffer: 0,
        multisampling: 0,
        viewport: eframe::egui::ViewportBuilder::default()
            .with_title("Indexa")
            .with_icon(icon)
            .with_inner_size([1280.0, 800.0])
            .with_min_inner_size([860.0, 600.0]),
        ..Default::default()
    };

    let initial_path = first_path;
    let _ = eframe::run_native(
        "Indexa",
        options,
        Box::new(move |cc| Ok(Box::new(gui::IndexaApp::new(cc, initial_path)))),
    );
}
