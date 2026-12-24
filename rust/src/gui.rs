use crate::resolver::{
    build_csv_report, build_json_report, build_markdown_report, clear_lookup_cache,
    load_lookup_cache, lookup_cache_stats, make_agent, resolve_curseforge_proxy,
    resolve_modrinth_batch, resolve_modrinth_search, save_lookup_cache, ResolvedLink, ResolvedMod,
};
use crate::scanner::{
    discover_launcher_saves, discover_saves_in_dir, scan_path, DetectedSave, ModBucket,
    ScanMetadata, ScanProgress,
};
use eframe::egui::text::{CCursor, CCursorRange, LayoutJob};
use eframe::egui::{
    self, Align, Align2, Area, CentralPanel, Color32, Context, CursorIcon, FontData,
    FontDefinitions, FontFamily, FontId, Frame, Id, Key, Layout, Margin, Order, Pos2, Rect,
    RichText, Rounding, ScrollArea, Sense, Stroke, TextEdit, TextFormat, Ui, UiBuilder, Vec2,
    Visuals,
};
use rayon::prelude::*;
use std::collections::{HashMap, HashSet};
use std::fs;
use std::path::PathBuf;
use std::sync::atomic::{AtomicBool, AtomicUsize, Ordering};
use std::sync::mpsc::{self, Receiver, Sender};
use std::sync::{Arc, Mutex};
use std::thread;

// Exact monochrome Tailwind palette from web preview
const C_BLACK: Color32 = Color32::from_rgb(0, 0, 0);
const C_N950: Color32 = Color32::from_rgb(10, 10, 10);
const C_N900: Color32 = Color32::from_rgb(23, 23, 23);
const C_N800: Color32 = Color32::from_rgb(38, 38, 38);
const C_N700: Color32 = Color32::from_rgb(64, 64, 64);
const C_N600: Color32 = Color32::from_rgb(82, 82, 82);
const C_N500: Color32 = Color32::from_rgb(115, 115, 115);
const C_N400: Color32 = Color32::from_rgb(163, 163, 163);
const C_N300: Color32 = Color32::from_rgb(212, 212, 212);
const C_N200: Color32 = Color32::from_rgb(229, 229, 229);
const C_N100: Color32 = Color32::from_rgb(245, 245, 245);
const C_N50: Color32 = Color32::from_rgb(250, 250, 250);
const C_WHITE: Color32 = Color32::from_rgb(255, 255, 255);

// Light-view bucket tints matching ReportDocument.tsx
const C_EMERALD_BG: Color32 = Color32::from_rgb(236, 253, 245);
const C_EMERALD_BORDER: Color32 = Color32::from_rgb(167, 243, 208);
const C_EMERALD_TEXT: Color32 = Color32::from_rgb(4, 120, 87);
const C_BLUE_BG: Color32 = Color32::from_rgb(239, 246, 255);
const C_BLUE_BORDER: Color32 = Color32::from_rgb(191, 219, 254);
const C_BLUE_TEXT: Color32 = Color32::from_rgb(29, 78, 216);
const C_BLUE_HOVER: Color32 = Color32::from_rgb(30, 58, 138);
const C_AMBER_BG: Color32 = Color32::from_rgb(255, 251, 235);
const C_AMBER_BORDER: Color32 = Color32::from_rgb(253, 230, 138);
const C_AMBER_TEXT: Color32 = Color32::from_rgb(146, 64, 14);

// Light scrollbar colors matching src/index.css
const C_LIGHT_TRACK: Color32 = Color32::from_rgb(243, 243, 243);
const C_LIGHT_THUMB: Color32 = Color32::from_rgb(196, 196, 196);
const C_LIGHT_THUMB_HOVER: Color32 = Color32::from_rgb(154, 154, 154);

#[inline]
fn stroke1(color: Color32) -> Stroke {
    Stroke::new(1.0_f32, color)
}

#[inline]
fn snap(v: f32) -> f32 {
    v.round()
}

#[inline]
fn snap_rect(r: Rect) -> Rect {
    Rect::from_min_max(
        Pos2::new(snap(r.left()), snap(r.top())),
        Pos2::new(snap(r.right()), snap(r.bottom())),
    )
}

#[inline]
fn stroke_inside(p: &egui::Painter, rect: Rect, color: Color32) {
    let r = snap_rect(rect).shrink(0.5_f32);
    if r.width() > 0.0_f32 && r.height() > 0.0_f32 {
        p.rect_stroke(r, Rounding::ZERO, stroke1(color));
    }
}

/// Centers text vertically by the rendered cap-height ink bounds of "H" so fonts
/// with asymmetric ascent/descent metrics (Segoe UI, Consolas) align dead-center.
fn paint_text_vcentered(
    p: &egui::Painter,
    x: f32,
    cy: f32,
    align_x: Align,
    text: impl Into<String>,
    font: FontId,
    color: Color32,
) {
    let s: String = text.into();
    let ref_g = p.layout_no_wrap("H".into(), font.clone(), color);
    let g = p.layout_no_wrap(s, font, color);
    let draw_x = match align_x {
        Align::Min => x - g.rect.left(),
        Align::Center => x - g.rect.center().x,
        Align::Max => x - g.rect.right(),
    };
    let cap_mid_y = if ref_g.mesh_bounds.height() > 0.0_f32 {
        ref_g.mesh_bounds.center().y
    } else {
        g.rect.center().y
    };
    p.galley(Pos2::new(snap(draw_x), snap(cy - cap_mid_y)), g, color);
}

fn font_baseline_offset(p: &egui::Painter, font: FontId) -> f32 {
    let ref_g = p.layout_no_wrap("H".into(), font, C_WHITE);
    if ref_g.mesh_bounds.height() > 0.0_f32 {
        ref_g.mesh_bounds.bottom()
    } else {
        ref_g.size().y
    }
}

/// Returns a singleline TextEdit rect whose rendered cap-height ink center matches box_rect.center().y.
fn centered_singleline_rect(
    ui: &Ui,
    box_rect: Rect,
    pad_left: f32,
    pad_right: f32,
    font: &FontId,
) -> Rect {
    let row_h = ui.fonts(|f| f.row_height(font));
    let ref_g = ui.painter().layout_no_wrap("H".into(), font.clone(), C_WHITE);
    let cap_mid_y = if ref_g.mesh_bounds.height() > 0.0_f32 {
        ref_g.mesh_bounds.center().y
    } else {
        row_h * 0.5_f32
    };
    let top = snap(box_rect.center().y - cap_mid_y);
    Rect::from_min_size(
        Pos2::new(box_rect.left() + pad_left, top),
        Vec2::new((box_rect.width() - pad_left - pad_right).max(20.0_f32), row_h),
    )
}

#[inline]
fn editorial_font(size: f32) -> FontId {
    FontId::new(size, FontFamily::Name("editorial".into()))
}

#[inline]
fn sans_font(size: f32) -> FontId {
    FontId::new(size, FontFamily::Proportional)
}

#[inline]
fn sans_bold(size: f32) -> FontId {
    FontId::new(size, FontFamily::Name("sans_bold".into()))
}

#[inline]
fn mono_font(size: f32) -> FontId {
    FontId::new(size, FontFamily::Monospace)
}

fn truncate_to_width(p: &egui::Painter, text: &str, font: &FontId, max_w: f32) -> String {
    if max_w <= 8.0_f32 {
        return String::new();
    }
    if p.layout_no_wrap(text.to_string(), font.clone(), C_WHITE).size().x <= max_w {
        return text.to_string();
    }
    let chars: Vec<char> = text.chars().collect();
    let mut lo = 0usize;
    let mut hi = chars.len();
    while lo < hi {
        let mid = (lo + hi + 1) / 2;
        let mut cand: String = chars[..mid].iter().collect();
        cand.push('…');
        if p.layout_no_wrap(cand, font.clone(), C_WHITE).size().x <= max_w {
            lo = mid;
        } else {
            hi = mid - 1;
        }
    }
    let mut out: String = chars[..lo].iter().collect();
    out.push('…');
    out
}

fn estimate_card_height(m: &ResolvedMod, is_light: bool) -> f32 {
    let hdr_h = if is_light { 30.0_f32 } else { 34.0_f32 };
    let body_pad = if is_light { 20.0_f32 } else { 24.0_f32 };
    let gap = if is_light { 10.0_f32 } else { 12.0_f32 };
    let mut h = hdr_h + body_pad + 20.0_f32;
    let has_summary = m
        .modrinth
        .as_ref()
        .or(m.curseforge.as_ref())
        .map_or(false, |l| !l.summary.is_empty());
    if has_summary {
        h += 24.0_f32 + gap;
    }
    if !m.evidence.is_empty() {
        h += gap + 28.0_f32 + (m.evidence.len() as f32) * 34.0_f32;
    }
    h
}

fn format_commas(n: u64) -> String {
    let s = n.to_string();
    let bytes = s.as_bytes();
    let mut out = String::with_capacity(s.len() + s.len() / 3);
    for (i, &b) in bytes.iter().enumerate() {
        if i > 0 && (bytes.len() - i) % 3 == 0 {
            out.push(',');
        }
        out.push(b as char);
    }
    out
}

fn slugify(name: &str) -> String {
    let mut out = String::new();
    let mut last_dash = false;
    for ch in name.chars() {
        if ch.is_ascii_alphanumeric() {
            out.push(ch.to_ascii_lowercase());
            last_dash = false;
        } else if !last_dash && !out.is_empty() {
            out.push('-');
            last_dash = true;
        }
    }
    out.trim_matches('-').to_string()
}

fn bucket_styles(bucket: ModBucket, is_light: bool) -> (Color32, Color32, Color32) {
    if is_light {
        match bucket {
            ModBucket::Active => (C_EMERALD_BG, C_EMERALD_BORDER, C_EMERALD_TEXT),
            ModBucket::RequiredDependency => (C_BLUE_BG, C_BLUE_BORDER, C_BLUE_TEXT),
            ModBucket::HistoricalRemoved => (C_AMBER_BG, C_AMBER_BORDER, C_AMBER_TEXT),
            ModBucket::Unresolved => (C_N100, C_N300, C_N700),
        }
    } else {
        (C_N950, C_N800, C_N200)
    }
}

fn bucket_jump_label(b: ModBucket) -> &'static str {
    match b {
        ModBucket::Active => "Active",
        ModBucket::RequiredDependency => "Deps",
        ModBucket::HistoricalRemoved => "Removed",
        ModBucket::Unresolved => "Unresolved",
    }
}

#[derive(Clone, Copy, PartialEq, Eq)]
enum PreviewTone {
    Light,
    Dark,
}

fn indexa_prefs_dir() -> Option<PathBuf> {
    let base = std::env::var_os("APPDATA")
        .or_else(|| std::env::var_os("LOCALAPPDATA"))
        .or_else(|| std::env::var_os("XDG_CONFIG_HOME"))
        .or_else(|| {
            std::env::var_os("HOME").map(|h| PathBuf::from(h).join(".config").into_os_string())
        })?;
    Some(PathBuf::from(base).join("Indexa"))
}

fn load_saved_tone() -> PreviewTone {
    let Some(dir) = indexa_prefs_dir() else {
        return PreviewTone::Light;
    };
    match fs::read_to_string(dir.join("tone.txt")) {
        Ok(raw) if raw.trim().eq_ignore_ascii_case("dark") => PreviewTone::Dark,
        _ => PreviewTone::Light,
    }
}

fn save_tone_pref(tone: PreviewTone) {
    let Some(dir) = indexa_prefs_dir() else {
        return;
    };
    let _ = fs::create_dir_all(&dir);
    let val = match tone {
        PreviewTone::Light => "light",
        PreviewTone::Dark => "dark",
    };
    let _ = fs::write(dir.join("tone.txt"), val);
}

fn load_saved_proxy() -> String {
    let Some(dir) = indexa_prefs_dir() else {
        return String::new();
    };
    fs::read_to_string(dir.join("proxy.txt"))
        .map(|s| s.trim().to_string())
        .unwrap_or_default()
}

fn save_proxy_pref(url: &str) {
    let Some(dir) = indexa_prefs_dir() else {
        return;
    };
    let path = dir.join("proxy.txt");
    let clean = url.trim();
    if clean.is_empty() {
        let _ = fs::remove_file(path);
    } else {
        let _ = fs::create_dir_all(&dir);
        let _ = fs::write(path, clean);
    }
}

const MAX_RECENT_WORLDS: usize = 6;

#[derive(Clone, serde::Serialize, serde::Deserialize)]
struct RecentWorldEntry {
    path: String,
    level_name: String,
    folder_name: String,
    mc_version: String,
    loader: String,
    mod_count: usize,
}

fn load_recent_worlds() -> Vec<RecentWorldEntry> {
    let Some(dir) = indexa_prefs_dir() else {
        return Vec::new();
    };
    let Ok(raw) = fs::read_to_string(dir.join("recent_worlds.json")) else {
        return Vec::new();
    };
    serde_json::from_str::<Vec<RecentWorldEntry>>(&raw)
        .map(|mut v| {
            v.truncate(MAX_RECENT_WORLDS);
            v
        })
        .unwrap_or_default()
}

fn save_recent_worlds(items: &[RecentWorldEntry]) {
    let Some(dir) = indexa_prefs_dir() else {
        return;
    };
    let path = dir.join("recent_worlds.json");
    if items.is_empty() {
        let _ = fs::remove_file(path);
        return;
    }
    let _ = fs::create_dir_all(&dir);
    if let Ok(json) = serde_json::to_string(&items[..items.len().min(MAX_RECENT_WORLDS)]) {
        let _ = fs::write(path, json);
    }
}

const MAX_CUSTOM_ROOTS: usize = 12;

fn load_custom_roots() -> Vec<PathBuf> {
    let Some(dir) = indexa_prefs_dir() else {
        return Vec::new();
    };
    let Ok(raw) = fs::read_to_string(dir.join("custom_roots.txt")) else {
        return Vec::new();
    };
    raw.lines()
        .map(str::trim)
        .filter(|l| !l.is_empty())
        .map(PathBuf::from)
        .filter(|p| p.is_dir())
        .take(MAX_CUSTOM_ROOTS)
        .collect()
}

fn save_custom_roots(roots: &[PathBuf]) {
    let Some(dir) = indexa_prefs_dir() else {
        return;
    };
    let path = dir.join("custom_roots.txt");
    if roots.is_empty() {
        let _ = fs::remove_file(path);
        return;
    }
    let _ = fs::create_dir_all(&dir);
    let body = roots
        .iter()
        .take(MAX_CUSTOM_ROOTS)
        .map(|p| p.to_string_lossy().to_string())
        .collect::<Vec<_>>()
        .join("\n");
    let _ = fs::write(path, body);
}

#[derive(Clone, Copy, PartialEq, Eq)]
enum BucketFilter {
    All,
    Active,
    Removed,
    Deps,
    Unresolved,
}

impl BucketFilter {
    fn matches(self, b: ModBucket) -> bool {
        match self {
            BucketFilter::All => true,
            BucketFilter::Active => b == ModBucket::Active,
            BucketFilter::Removed => b == ModBucket::HistoricalRemoved,
            BucketFilter::Deps => b == ModBucket::RequiredDependency,
            BucketFilter::Unresolved => b == ModBucket::Unresolved,
        }
    }
}

#[derive(Clone, Copy, PartialEq, Eq)]
enum BatchFormat {
    Markdown,
    Json,
    Csv,
}

impl BatchFormat {
    fn label(self) -> &'static str {
        match self {
            BatchFormat::Markdown => "Markdown",
            BatchFormat::Json => "JSON",
            BatchFormat::Csv => "CSV",
        }
    }

    fn ext(self) -> &'static str {
        match self {
            BatchFormat::Markdown => "md",
            BatchFormat::Json => "json",
            BatchFormat::Csv => "csv",
        }
    }
}

enum ContextAction {
    ExportMarkdown,
    ToggleTone,
    ToggleHideClientOnly,
    BrowseFolder,
    ImportZip,
    OpenProxy,
    FocusMod(String),
    ToggleSelectMod(String),
    CopyText(String),
    OpenUrl(String),
}

enum MenuItem {
    Separator,
    Action {
        label: String,
        hint: Option<&'static str>,
        checked: bool,
        disabled: bool,
        action: ContextAction,
    },
}

struct OpenMenu {
    pos: Pos2,
    items: Vec<MenuItem>,
}

enum WorkerMsg {
    Progress(ScanProgress),
    ScanDone {
        metadata: ScanMetadata,
        mods: Vec<ResolvedMod>,
    },
    BatchResolved {
        updates: Vec<(usize, String, ResolvedLink)>,
        done: usize,
        total: usize,
    },
    ModResolved {
        index: usize,
        display_name: String,
        modrinth: Option<ResolvedLink>,
        curseforge: Option<ResolvedLink>,
        done: usize,
        total: usize,
    },
    ResolveComplete,
    Error(String),
}

pub struct IndexaApp {
    tone: PreviewTone,
    bucket_filter: BucketFilter,
    batch_format: BatchFormat,
    open_dropdown: Option<&'static str>,
    search: String,
    proxy_url: String,
    proxy_draft: String,
    cache_notice: Option<String>,
    show_proxy: bool,
    hide_client_only: bool,
    only_focused: bool,
    sidebar_width: f32,
    is_resizing: bool,
    is_scanning: bool,
    status_line: String,
    notice: Option<(String, f64)>,
    error_message: Option<String>,
    footer_expanded: bool,
    last_progress: ScanProgress,
    metadata: Option<ScanMetadata>,
    mods: Vec<ResolvedMod>,
    selected_ids: HashSet<String>,
    focused_id: Option<String>,
    scroll_to_mod: Option<String>,
    scroll_to_bucket: Option<ModBucket>,
    card_heights: HashMap<String, f32>,
    card_cache_key: (u32, bool, bool),
    menu: Option<OpenMenu>,
    rx: Option<Receiver<WorkerMsg>>,
    cancel_flag: Option<Arc<AtomicBool>>,
    startup_frames: u8,
    idle_trim_at: Option<f64>,
    active_scan_path: Option<PathBuf>,
    pending_initial_path: Option<PathBuf>,
    pending_select_all_search: bool,
    recent_worlds: Vec<RecentWorldEntry>,
    recent_menu_open: bool,
    recent_anchor_pos: Option<Pos2>,
    custom_roots: Vec<PathBuf>,
    detected_saves: Vec<DetectedSave>,
    saves_menu_open: bool,
    saves_anchor_pos: Option<Pos2>,
    saves_rx: Option<Receiver<Vec<DetectedSave>>>,
    is_discovering_saves: bool,
}

fn load_system_fonts(ctx: &Context) {
    let mut fonts = FontDefinitions::default();

    let serif_candidates = [
        r"C:\Windows\Fonts\times.ttf",
        r"C:\Windows\Fonts\georgia.ttf",
        "/usr/share/fonts/truetype/liberation/LiberationSerif-Regular.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf",
    ];
    let mut serif_loaded = false;
    for path in serif_candidates {
        if let Ok(bytes) = fs::read(path) {
            fonts
                .font_data
                .insert("editorial_serif".into(), FontData::from_owned(bytes));
            fonts
                .families
                .entry(FontFamily::Name("editorial".into()))
                .or_default()
                .push("editorial_serif".into());
            serif_loaded = true;
            break;
        }
    }
    if !serif_loaded {
        let fallback = fonts
            .families
            .get(&FontFamily::Proportional)
            .cloned()
            .unwrap_or_default();
        fonts
            .families
            .insert(FontFamily::Name("editorial".into()), fallback);
    }

    let sans_candidates = [
        r"C:\Windows\Fonts\segoeui.ttf",
        r"C:\Windows\Fonts\arial.ttf",
    ];
    let mut sans_loaded = false;
    for path in sans_candidates {
        if let Ok(bytes) = fs::read(path) {
            fonts
                .font_data
                .insert("win_sans".into(), FontData::from_owned(bytes));
            fonts
                .families
                .entry(FontFamily::Proportional)
                .or_default()
                .insert(0, "win_sans".into());
            sans_loaded = true;
            break;
        }
    }

    let bold_candidates = [
        r"C:\Windows\Fonts\segoeuib.ttf",
        r"C:\Windows\Fonts\arialbd.ttf",
    ];
    let mut bold_loaded = false;
    for path in bold_candidates {
        if let Ok(bytes) = fs::read(path) {
            fonts
                .font_data
                .insert("win_sans_bold".into(), FontData::from_owned(bytes));
            fonts
                .families
                .entry(FontFamily::Name("sans_bold".into()))
                .or_default()
                .push("win_sans_bold".into());
            bold_loaded = true;
            break;
        }
    }
    if !bold_loaded {
        let fallback = fonts
            .families
            .get(&FontFamily::Proportional)
            .cloned()
            .unwrap_or_default();
        fonts
            .families
            .insert(FontFamily::Name("sans_bold".into()), fallback);
    }

    let mono_candidates = [
        r"C:\Windows\Fonts\consola.ttf",
        r"C:\Windows\Fonts\lucon.ttf",
    ];
    let mut mono_loaded = false;
    for path in mono_candidates {
        if let Ok(bytes) = fs::read(path) {
            fonts
                .font_data
                .insert("win_mono".into(), FontData::from_owned(bytes));
            fonts
                .families
                .entry(FontFamily::Monospace)
                .or_default()
                .insert(0, "win_mono".into());
            mono_loaded = true;
            break;
        }
    }

    if sans_loaded && mono_loaded {
        fonts
            .families
            .entry(FontFamily::Proportional)
            .or_default()
            .push("win_mono".into());
        fonts
            .families
            .entry(FontFamily::Monospace)
            .or_default()
            .push("win_sans".into());
    }

    ctx.set_fonts(fonts);
}

fn apply_sharp_dark_theme(ctx: &Context) {
    let mut visuals = Visuals::dark();
    visuals.panel_fill = C_BLACK;
    visuals.window_fill = C_BLACK;
    visuals.extreme_bg_color = C_BLACK;
    visuals.faint_bg_color = C_N950;
    visuals.override_text_color = None;
    visuals.window_stroke = stroke1(C_N700);
    visuals.window_rounding = Rounding::ZERO;
    visuals.menu_rounding = Rounding::ZERO;
    visuals.widgets.noninteractive.bg_fill = C_BLACK;
    visuals.widgets.noninteractive.bg_stroke = stroke1(C_N800);
    visuals.widgets.noninteractive.fg_stroke = stroke1(C_N300);
    visuals.widgets.noninteractive.rounding = Rounding::ZERO;
    visuals.widgets.inactive.bg_fill = C_BLACK;
    visuals.widgets.inactive.bg_stroke = stroke1(C_N800);
    visuals.widgets.inactive.fg_stroke = stroke1(C_N200);
    visuals.widgets.inactive.rounding = Rounding::ZERO;
    visuals.widgets.hovered.bg_fill = C_N950;
    visuals.widgets.hovered.bg_stroke = stroke1(C_N500);
    visuals.widgets.hovered.fg_stroke = stroke1(C_WHITE);
    visuals.widgets.hovered.rounding = Rounding::ZERO;
    visuals.widgets.active.bg_fill = C_WHITE;
    visuals.widgets.active.bg_stroke = stroke1(C_WHITE);
    visuals.widgets.active.fg_stroke = stroke1(C_BLACK);
    visuals.widgets.active.rounding = Rounding::ZERO;
    visuals.selection.bg_fill = C_WHITE;
    visuals.selection.stroke = stroke1(C_BLACK);
    visuals.text_cursor.stroke = Stroke::new(1.0_f32, C_WHITE);
    ctx.set_visuals(visuals);

    let mut style = (*ctx.style()).clone();
    style.spacing.item_spacing = Vec2::new(6.0_f32, 4.0_f32);
    style.spacing.scroll.floating = false;
    style.spacing.scroll.bar_width = 6.0_f32;
    style.spacing.scroll.bar_inner_margin = 0.0_f32;
    style.spacing.scroll.bar_outer_margin = 0.0_f32;
    style.spacing.scroll.handle_min_length = 28.0_f32;
    style.interaction.selectable_labels = false;
    ctx.set_style(style);
}

fn apply_scroll_theme(ui: &mut Ui, is_light: bool) {
    let v = &mut ui.style_mut().visuals;
    if is_light {
        v.extreme_bg_color = C_LIGHT_TRACK;
        v.widgets.inactive.bg_fill = C_LIGHT_THUMB;
        v.widgets.inactive.bg_stroke = Stroke::NONE;
        v.widgets.hovered.bg_fill = C_LIGHT_THUMB_HOVER;
        v.widgets.hovered.bg_stroke = Stroke::NONE;
        v.widgets.active.bg_fill = Color32::from_rgb(120, 120, 120);
        v.widgets.active.bg_stroke = Stroke::NONE;
    } else {
        v.extreme_bg_color = C_BLACK;
        v.widgets.inactive.bg_fill = C_N800;
        v.widgets.inactive.bg_stroke = Stroke::NONE;
        v.widgets.hovered.bg_fill = C_N700;
        v.widgets.hovered.bg_stroke = Stroke::NONE;
        v.widgets.active.bg_fill = C_N600;
        v.widgets.active.bg_stroke = Stroke::NONE;
    }
    let s = &mut ui.style_mut().spacing.scroll;
    s.floating = false;
    s.bar_width = 6.0_f32;
    s.bar_inner_margin = 0.0_f32;
    s.bar_outer_margin = 0.0_f32;
    s.handle_min_length = 28.0_f32;
}

/// Paints the subtle Quota horizontal + vertical grid with elliptical radial vignette fade.
/// Uses pre-faded opaque grayscale RGB so glow's linear-space blending matches CSS opacity.
fn paint_quota_pattern(ui: &Ui, rect: Rect, alpha_scale: f32) {
    let p = ui.painter().with_clip_rect(rect);
    let cx = rect.center().x;
    let cy = rect.center().y;
    let rx = (rect.width() * 0.78_f32).max(1.0_f32);
    let ry = (rect.height() * 0.72_f32).max(1.0_f32);

    let vignette = |d: f32| -> f32 {
        if d >= 1.0_f32 {
            0.0_f32
        } else if d <= 0.62_f32 {
            let t = d / 0.62_f32;
            0.95_f32 + (0.45_f32 - 0.95_f32) * t
        } else {
            let t = (d - 0.62_f32) / 0.38_f32;
            0.45_f32 * (1.0_f32 - t)
        }
    };

    let h_peak = 12.0_f32 * alpha_scale;
    let step_y = 28.0_f32;
    let segs_x = 18usize;
    let mut y = snap(rect.top()) + 0.5_f32;
    while y <= rect.bottom() {
        let dy = (y - cy) / ry;
        let seg_w = rect.width() / segs_x as f32;
        for i in 0..segs_x {
            let x0 = rect.left() + i as f32 * seg_w;
            let x1 = x0 + seg_w;
            let mx = (x0 + x1) * 0.5_f32;
            let d = (((mx - cx) / rx).powi(2) + dy * dy).sqrt();
            let g = (h_peak * vignette(d)).round() as u8;
            if g > 0 {
                p.line_segment(
                    [Pos2::new(x0, y), Pos2::new(x1, y)],
                    stroke1(Color32::from_rgb(g, g, g)),
                );
            }
        }
        y += step_y;
    }

    let v_peak = 7.0_f32 * alpha_scale;
    let step_x = 180.0_f32;
    let segs_y = 14usize;
    let mut x = snap(rect.left() + step_x * 0.5_f32) + 0.5_f32;
    while x <= rect.right() {
        let dx = (x - cx) / rx;
        let seg_h = rect.height() / segs_y as f32;
        for i in 0..segs_y {
            let y0 = rect.top() + i as f32 * seg_h;
            let y1 = y0 + seg_h;
            let my = (y0 + y1) * 0.5_f32;
            let d = (dx * dx + ((my - cy) / ry).powi(2)).sqrt();
            let g = (v_peak * vignette(d)).round() as u8;
            if g > 0 {
                p.line_segment(
                    [Pos2::new(x, y0), Pos2::new(x, y1)],
                    stroke1(Color32::from_rgb(g, g, g)),
                );
            }
        }
        x += step_x;
    }
}

// ===== Crisp Lucide-matched vector icons (pixel-snapped, symmetric) =====

fn draw_check_mark(p: &egui::Painter, rect: Rect, color: Color32, width: f32) {
    let a = Pos2::new(rect.left() + rect.width() * 0.22_f32, rect.top() + rect.height() * 0.53_f32);
    let b = Pos2::new(rect.left() + rect.width() * 0.42_f32, rect.top() + rect.height() * 0.73_f32);
    let c = Pos2::new(rect.left() + rect.width() * 0.79_f32, rect.top() + rect.height() * 0.28_f32);
    let st = Stroke::new(width, color);
    p.line_segment([a, b], st);
    p.line_segment([b, c], st);
}

fn draw_chevron_v(p: &egui::Painter, center: Pos2, size: f32, up: bool, color: Color32) {
    let cx = snap(center.x);
    let cy = snap(center.y);
    let hw = (size * 0.42_f32).round();
    let hh = (size * 0.22_f32).round();
    let st = Stroke::new(1.3_f32, color);
    if up {
        p.line_segment([Pos2::new(cx - hw, cy + hh), Pos2::new(cx, cy - hh)], st);
        p.line_segment([Pos2::new(cx, cy - hh), Pos2::new(cx + hw, cy + hh)], st);
    } else {
        p.line_segment([Pos2::new(cx - hw, cy - hh), Pos2::new(cx, cy + hh)], st);
        p.line_segment([Pos2::new(cx, cy + hh), Pos2::new(cx + hw, cy - hh)], st);
    }
}

fn draw_close_x(p: &egui::Painter, center: Pos2, size: f32, color: Color32) {
    let cx = snap(center.x);
    let cy = snap(center.y);
    let h = size * 0.42_f32;
    let st = Stroke::new(1.3_f32, color);
    p.line_segment([Pos2::new(cx - h, cy - h), Pos2::new(cx + h, cy + h)], st);
    p.line_segment([Pos2::new(cx + h, cy - h), Pos2::new(cx - h, cy + h)], st);
}

fn draw_search_icon(p: &egui::Painter, center: Pos2, color: Color32) {
    let cx = snap(center.x) - 1.0_f32;
    let cy = snap(center.y) - 1.0_f32;
    let st = Stroke::new(1.3_f32, color);
    p.circle_stroke(Pos2::new(cx, cy), 4.0_f32, st);
    p.line_segment([Pos2::new(cx + 2.9_f32, cy + 2.9_f32), Pos2::new(cx + 5.7_f32, cy + 5.7_f32)], st);
}

fn draw_ext_link_icon(p: &egui::Painter, rect: Rect, color: Color32) {
    let st = Stroke::new(1.1_f32, color);
    let l = snap(rect.left()) + 1.5_f32;
    let r = snap(rect.right()) - 1.5_f32;
    let t = snap(rect.top()) + 1.5_f32;
    let b = snap(rect.bottom()) - 1.5_f32;
    p.line_segment([Pos2::new(l, t + 2.0_f32), Pos2::new(l, b)], st);
    p.line_segment([Pos2::new(l, b), Pos2::new(r - 2.0_f32, b)], st);
    p.line_segment([Pos2::new(l, t + 2.0_f32), Pos2::new(l + 3.0_f32, t + 2.0_f32)], st);
    p.line_segment([Pos2::new(r - 2.0_f32, b), Pos2::new(r - 2.0_f32, b - 3.0_f32)], st);
    p.line_segment([Pos2::new(l + 3.5_f32, b - 3.5_f32), Pos2::new(r, t)], st);
    p.line_segment([Pos2::new(r - 3.5_f32, t), Pos2::new(r, t)], st);
    p.line_segment([Pos2::new(r, t), Pos2::new(r, t + 3.5_f32)], st);
}

fn draw_gear_icon(p: &egui::Painter, center: Pos2, color: Color32) {
    let c = Pos2::new(snap(center.x), snap(center.y));
    let st = Stroke::new(1.15_f32, color);
    p.circle_stroke(c, 3.0_f32, st);
    p.circle_stroke(c, 1.1_f32, st);
    for i in 0..8 {
        let ang = (i as f32) * std::f32::consts::FRAC_PI_4;
        let inner = Pos2::new(c.x + ang.cos() * 3.1_f32, c.y + ang.sin() * 3.1_f32);
        let outer = Pos2::new(c.x + ang.cos() * 4.8_f32, c.y + ang.sin() * 4.8_f32);
        p.line_segment([inner, outer], st);
    }
}

fn draw_history_icon(p: &egui::Painter, center: Pos2, color: Color32) {
    let c = Pos2::new(snap(center.x), snap(center.y));
    let st = Stroke::new(1.15_f32, color);
    p.circle_stroke(c, 4.4_f32, st);
    p.line_segment([c, Pos2::new(c.x, c.y - 2.6_f32)], st);
    p.line_segment([c, Pos2::new(c.x + 2.2_f32, c.y + 0.8_f32)], st);
}

fn draw_folder_icon(p: &egui::Painter, rect: Rect, color: Color32) {
    let st = Stroke::new(1.2_f32, color);
    let l = snap(rect.left()) + 0.5_f32;
    let r = snap(rect.right()) - 0.5_f32;
    let t = snap(rect.top()) + 1.5_f32;
    let b = snap(rect.bottom()) - 1.5_f32;
    let mid_x = snap(l + (r - l) * 0.42_f32);
    let tab_y = t + 2.0_f32;
    let pts = [
        Pos2::new(l, t),
        Pos2::new(mid_x, t),
        Pos2::new(mid_x + 2.0_f32, tab_y),
        Pos2::new(r, tab_y),
        Pos2::new(r, b),
        Pos2::new(l, b),
        Pos2::new(l, t),
    ];
    for w in pts.windows(2) {
        p.line_segment([w[0], w[1]], st);
    }
}

fn draw_download_icon(p: &egui::Painter, rect: Rect, color: Color32) {
    let st = Stroke::new(1.25_f32, color);
    let cx = snap(rect.center().x);
    let l = snap(rect.left()) + 1.5_f32;
    let r = snap(rect.right()) - 1.5_f32;
    let t = snap(rect.top()) + 1.5_f32;
    let b = snap(rect.bottom()) - 1.5_f32;
    let tip_y = b - 3.0_f32;
    // Vertical shaft + crisp symmetric chevron arrow
    p.line_segment([Pos2::new(cx, t), Pos2::new(cx, tip_y)], st);
    p.line_segment([Pos2::new(cx - 3.0_f32, tip_y - 3.0_f32), Pos2::new(cx, tip_y)], st);
    p.line_segment([Pos2::new(cx + 3.0_f32, tip_y - 3.0_f32), Pos2::new(cx, tip_y)], st);
    // Open tray bracket matching Lucide Download
    p.line_segment([Pos2::new(l, b - 2.5_f32), Pos2::new(l, b)], st);
    p.line_segment([Pos2::new(l, b), Pos2::new(r, b)], st);
    p.line_segment([Pos2::new(r, b), Pos2::new(r, b - 2.5_f32)], st);
}

fn draw_file_icon(p: &egui::Painter, rect: Rect, color: Color32) {
    let st = Stroke::new(1.2_f32, color);
    let l = snap(rect.left()) + 2.0_f32;
    let r = snap(rect.right()) - 2.0_f32;
    let t = snap(rect.top()) + 0.5_f32;
    let b = snap(rect.bottom()) - 0.5_f32;
    let fold = 3.0_f32;
    let pts = [
        Pos2::new(l, t),
        Pos2::new(r - fold, t),
        Pos2::new(r, t + fold),
        Pos2::new(r, b),
        Pos2::new(l, b),
        Pos2::new(l, t),
    ];
    for w in pts.windows(2) {
        p.line_segment([w[0], w[1]], st);
    }
    p.line_segment([Pos2::new(r - fold, t), Pos2::new(r - fold, t + fold)], st);
    p.line_segment([Pos2::new(r - fold, t + fold), Pos2::new(r, t + fold)], st);
    let y1 = snap(t + (b - t) * 0.52_f32) + 0.5_f32;
    let y2 = snap(t + (b - t) * 0.74_f32) + 0.5_f32;
    p.line_segment([Pos2::new(l + 2.0_f32, y1), Pos2::new(r - 2.0_f32, y1)], st);
    p.line_segment([Pos2::new(l + 2.0_f32, y2), Pos2::new(r - 2.0_f32, y2)], st);
}

/// Symmetric dual-arc refresh icon matching Lucide RefreshCw.
fn draw_refresh_icon(p: &egui::Painter, center: Pos2, color: Color32) {
    let c = Pos2::new(snap(center.x), snap(center.y));
    let st = Stroke::new(1.2_f32, color);
    let r = 4.6_f32;
    let pi = std::f32::consts::PI;

    // Top-right arc: from -145 deg to -15 deg
    let a0 = -145.0_f32.to_radians();
    let a1 = -15.0_f32.to_radians();
    let steps = 10usize;
    for i in 0..steps {
        let t0 = a0 + (a1 - a0) * (i as f32 / steps as f32);
        let t1 = a0 + (a1 - a0) * ((i + 1) as f32 / steps as f32);
        p.line_segment(
            [Pos2::new(c.x + t0.cos() * r, c.y + t0.sin() * r), Pos2::new(c.x + t1.cos() * r, c.y + t1.sin() * r)],
            st,
        );
    }
    let tip1 = Pos2::new(c.x + a1.cos() * r, c.y + a1.sin() * r);
    p.line_segment([tip1, Pos2::new(tip1.x, tip1.y - 2.8_f32)], st);
    p.line_segment([tip1, Pos2::new(tip1.x - 2.8_f32, tip1.y)], st);

    // Bottom-left arc: rotated 180 deg
    let b0 = a0 + pi;
    let b1 = a1 + pi;
    for i in 0..steps {
        let t0 = b0 + (b1 - b0) * (i as f32 / steps as f32);
        let t1 = b0 + (b1 - b0) * ((i + 1) as f32 / steps as f32);
        p.line_segment(
            [Pos2::new(c.x + t0.cos() * r, c.y + t0.sin() * r), Pos2::new(c.x + t1.cos() * r, c.y + t1.sin() * r)],
            st,
        );
    }
    let tip2 = Pos2::new(c.x + b1.cos() * r, c.y + b1.sin() * r);
    p.line_segment([tip2, Pos2::new(tip2.x, tip2.y + 2.8_f32)], st);
    p.line_segment([tip2, Pos2::new(tip2.x + 2.8_f32, tip2.y)], st);
}

#[derive(Clone, Copy)]
enum BtnStyle {
    Subtle,
    OutlineInvert,
    PrimaryWhite,
}

#[derive(Clone, Copy)]
enum BtnIcon {
    None,
    Refresh,
    Folder,
    Download,
    File,
    Close,
}

#[allow(clippy::too_many_arguments)]
fn sharp_button(
    ui: &mut Ui,
    label: &str,
    height: f32,
    pad_x: f32,
    font: FontId,
    style: BtnStyle,
    icon: BtnIcon,
    enabled: bool,
    min_width: Option<f32>,
) -> egui::Response {
    let icon_space = if matches!(icon, BtnIcon::None) { 0.0_f32 } else { 19.0_f32 };
    let galley = ui.painter().layout_no_wrap(label.to_string(), font.clone(), C_WHITE);
    let natural_w = (pad_x * 2.0_f32 + icon_space + galley.size().x).ceil();
    let w = min_width.map_or(natural_w, |mw| mw.max(natural_w));
    let (rect, resp) = ui.allocate_exact_size(
        Vec2::new(w, height),
        if enabled { Sense::click() } else { Sense::hover() },
    );
    let hovered = enabled && resp.hovered();
    if hovered {
        ui.ctx().set_cursor_icon(CursorIcon::PointingHand);
    }

    let (bg, border, fg) = match style {
        BtnStyle::Subtle => {
            if !enabled {
                (C_BLACK, C_N800, C_N600)
            } else if hovered {
                (C_BLACK, C_N500, C_WHITE)
            } else {
                (C_BLACK, C_N800, C_N200)
            }
        }
        BtnStyle::OutlineInvert => {
            if !enabled {
                (C_BLACK, C_N800, C_N600)
            } else if hovered {
                (C_WHITE, C_WHITE, C_BLACK)
            } else {
                (C_BLACK, C_N700, C_WHITE)
            }
        }
        BtnStyle::PrimaryWhite => {
            if !enabled {
                (Color32::from_rgb(102, 102, 102), Color32::from_rgb(102, 102, 102), C_BLACK)
            } else if hovered {
                (C_N200, C_N200, C_BLACK)
            } else {
                (C_WHITE, C_WHITE, C_BLACK)
            }
        }
    };

    let p = ui.painter();
    let r = snap_rect(rect);
    p.rect_filled(r, Rounding::ZERO, bg);
    if border != bg {
        stroke_inside(p, r, border);
    }

    let total_content = icon_space + galley.size().x;
    let mut x = snap(r.center().x - total_content * 0.5_f32);
    let cy = snap(r.center().y);
    if !matches!(icon, BtnIcon::None) {
        let ir = Rect::from_center_size(Pos2::new(x + 6.5_f32, cy), Vec2::splat(13.0_f32));
        match icon {
            BtnIcon::Refresh => draw_refresh_icon(p, ir.center(), fg),
            BtnIcon::Folder => draw_folder_icon(p, ir, fg),
            BtnIcon::Download => draw_download_icon(p, ir, fg),
            BtnIcon::File => draw_file_icon(p, ir, fg),
            BtnIcon::Close => draw_close_x(p, ir.center(), 9.0_f32, fg),
            BtnIcon::None => {}
        }
        x += icon_space;
    }
    paint_text_vcentered(p, x, cy, Align::Min, label, font, fg);
    resp
}

fn sharp_checkbox(
    ui: &mut Ui,
    checked: &mut bool,
    label: Option<&str>,
    bordered: bool,
    mono_label: bool,
    enabled: bool,
) -> bool {
    let font = if mono_label { mono_font(10.5_f32) } else { sans_font(12.0_f32) };
    let text_w = label
        .map(|l| ui.painter().layout_no_wrap(l.to_string(), font.clone(), C_WHITE).size().x + 8.0_f32)
        .unwrap_or(0.0_f32);
    let pad_x = if bordered { 10.0_f32 } else { 0.0_f32 };
    let h = if bordered { 32.0_f32 } else { 18.0_f32 };
    let w = (pad_x * 2.0_f32 + 14.0_f32 + text_w).ceil();
    let (rect, resp) = ui.allocate_exact_size(
        Vec2::new(w, h),
        if enabled { Sense::click() } else { Sense::hover() },
    );
    let hovered = enabled && resp.hovered();
    if hovered {
        ui.ctx().set_cursor_icon(CursorIcon::PointingHand);
    }
    let changed = enabled && resp.clicked();
    if changed {
        *checked = !*checked;
    }

    let p = ui.painter();
    let r = snap_rect(rect);
    if bordered {
        let border = if hovered { C_N500 } else { C_N800 };
        p.rect_filled(r, Rounding::ZERO, C_BLACK);
        stroke_inside(p, r, border);
    }

    let cy = snap(r.center().y);
    let box_rect = Rect::from_min_size(
        Pos2::new(snap(r.left() + pad_x), snap(cy - 7.0_f32)),
        Vec2::splat(14.0_f32),
    );
    let (box_bg, box_border) = if *checked {
        (C_WHITE, C_WHITE)
    } else if hovered {
        (C_BLACK, C_N300)
    } else {
        (C_BLACK, C_N600)
    };
    p.rect_filled(box_rect, Rounding::ZERO, box_bg);
    if box_border != box_bg {
        stroke_inside(p, box_rect, box_border);
    }
    if *checked {
        draw_check_mark(p, box_rect, C_BLACK, 2.0_f32);
    }

    if let Some(l) = label {
        let tc = if !enabled {
            C_N600
        } else if hovered {
            C_WHITE
        } else if bordered {
            C_N200
        } else {
            C_N400
        };
        paint_text_vcentered(p, box_rect.right() + 8.0_f32, cy, Align::Min, l, font, tc);
    }
    changed
}

#[allow(clippy::too_many_arguments)]
fn sharp_select<T: Copy + Eq>(
    ui: &mut Ui,
    id: &'static str,
    open_dropdown: &mut Option<&'static str>,
    value: &mut T,
    options: &[(T, &'static str)],
    width: f32,
    height: f32,
    open_up: bool,
) -> bool {
    let is_open = *open_dropdown == Some(id);
    let selected_label = options
        .iter()
        .find(|(v, _)| *v == *value)
        .map(|(_, l)| *l)
        .unwrap_or("");
    let (rect, resp) = ui.allocate_exact_size(Vec2::new(width, height), Sense::click());
    if resp.hovered() {
        ui.ctx().set_cursor_icon(CursorIcon::PointingHand);
    }
    if resp.clicked() {
        *open_dropdown = if is_open { None } else { Some(id) };
    }
    let p = ui.painter();
    let r = snap_rect(rect);
    let border = if is_open {
        C_WHITE
    } else if resp.hovered() {
        C_N500
    } else {
        C_N800
    };
    let fg = if is_open || resp.hovered() { C_WHITE } else { C_N200 };
    p.rect_filled(r, Rounding::ZERO, C_BLACK);
    stroke_inside(p, r, border);
    let cy = snap(r.center().y);
    paint_text_vcentered(p, r.left() + 10.0_f32, cy, Align::Min, selected_label, mono_font(11.0_f32), fg);
    draw_chevron_v(
        p,
        Pos2::new(r.right() - 12.0_f32, cy),
        9.0_f32,
        is_open,
        if is_open { C_WHITE } else { C_N500 },
    );

    let mut changed = false;
    if is_open {
        let item_h = 26.0_f32;
        let list_h = options.len() as f32 * item_h + 4.0_f32;
        let y = if open_up {
            rect.top() - list_h - 4.0_f32
        } else {
            rect.bottom() + 4.0_f32
        };
        let popup_w = width.max(132.0_f32);
        let area_resp = Area::new(Id::new(id).with("popup"))
            .order(Order::Foreground)
            .fixed_pos(Pos2::new(rect.left(), y))
            .show(ui.ctx(), |ui| {
                Frame::none()
                    .fill(C_BLACK)
                    .stroke(stroke1(C_N700))
                    .inner_margin(Margin::symmetric(0.0_f32, 2.0_f32))
                    .show(ui, |ui| {
                        ui.set_min_width(popup_w);
                        ui.spacing_mut().item_spacing.y = 0.0_f32;
                        for &(opt_val, opt_label) in options {
                            let is_sel = opt_val == *value;
                            let (row_r, row_resp) = ui.allocate_exact_size(
                                Vec2::new(popup_w, item_h),
                                Sense::click(),
                            );
                            let rh = row_resp.hovered();
                            if rh {
                                ui.ctx().set_cursor_icon(CursorIcon::PointingHand);
                            }
                            let (rbg, rfg) = if is_sel {
                                (C_WHITE, C_BLACK)
                            } else if rh {
                                (C_N900, C_WHITE)
                            } else {
                                (C_BLACK, C_N300)
                            };
                            let rp = ui.painter();
                            rp.rect_filled(row_r, Rounding::ZERO, rbg);
                            paint_text_vcentered(
                                rp,
                                row_r.left() + 10.0_f32,
                                snap(row_r.center().y),
                                Align::Min,
                                opt_label,
                                mono_font(11.0_f32),
                                rfg,
                            );
                            if is_sel {
                                draw_check_mark(
                                    rp,
                                    Rect::from_center_size(
                                        Pos2::new(row_r.right() - 14.0_f32, snap(row_r.center().y)),
                                        Vec2::splat(11.0_f32),
                                    ),
                                    C_BLACK,
                                    2.0_f32,
                                );
                            }
                            if row_resp.clicked() {
                                *value = opt_val;
                                *open_dropdown = None;
                                changed = true;
                            }
                        }
                    });
            });
        let clicked_outside = ui.ctx().input(|i| {
            i.pointer.primary_clicked()
                && i.pointer.interact_pos().map_or(false, |pos| {
                    !rect.contains(pos) && !area_resp.response.rect.contains(pos)
                })
        });
        if clicked_outside || ui.ctx().input(|i| i.key_pressed(Key::Escape)) {
            *open_dropdown = None;
        }
    }
    changed
}

impl IndexaApp {
    pub fn new(cc: &eframe::CreationContext<'_>, initial_path: Option<PathBuf>) -> Self {
        load_system_fonts(&cc.egui_ctx);
        apply_sharp_dark_theme(&cc.egui_ctx);
        let initial_tone = load_saved_tone();
        let initial_proxy = load_saved_proxy();
        let initial_recent = load_recent_worlds();
        let initial_roots = load_custom_roots();
        let (stx, srx) = mpsc::channel();
        let roots_bg = initial_roots.clone();
        let ctx_bg = cc.egui_ctx.clone();
        thread::spawn(move || {
            let found = discover_launcher_saves(&roots_bg);
            let _ = stx.send(found);
            ctx_bg.request_repaint();
        });
        Self {
            tone: initial_tone,
            bucket_filter: BucketFilter::All,
            batch_format: BatchFormat::Markdown,
            open_dropdown: None,
            search: String::new(),
            proxy_url: initial_proxy,
            proxy_draft: String::new(),
            cache_notice: None,
            show_proxy: false,
            hide_client_only: false,
            only_focused: false,
            sidebar_width: 320.0_f32,
            is_resizing: false,
            is_scanning: false,
            status_line: "Ready to scan a Java 1.13+ save folder or .zip archive".into(),
            notice: None,
            error_message: None,
            footer_expanded: false,
            last_progress: ScanProgress {
                stage: "idle".into(),
                message: "Ready to scan a Java 1.13+ save folder or .zip archive".into(),
                files_done: 0,
                files_total: 0,
                chunks_scanned: 0,
                elapsed_ms: 0,
            },
            metadata: None,
            mods: Vec::new(),
            selected_ids: HashSet::new(),
            focused_id: None,
            scroll_to_mod: None,
            scroll_to_bucket: None,
            card_heights: HashMap::new(),
            card_cache_key: (0, initial_tone == PreviewTone::Light, false),
            menu: None,
            rx: None,
            cancel_flag: None,
            startup_frames: 0,
            idle_trim_at: None,
            active_scan_path: None,
            pending_initial_path: initial_path,
            pending_select_all_search: false,
            recent_worlds: initial_recent,
            recent_menu_open: false,
            recent_anchor_pos: None,
            custom_roots: initial_roots,
            detected_saves: Vec::new(),
            saves_menu_open: false,
            saves_anchor_pos: None,
            saves_rx: Some(srx),
            is_discovering_saves: true,
        }
    }

    fn format_cache_notice() -> String {
        let (entries, bytes) = lookup_cache_stats();
        if entries == 0 {
            "Lookup cache: empty".into()
        } else {
            let kb = bytes as f64 / 1024.0;
            format!("Lookup cache: {entries} mods ({kb:.1} KB)")
        }
    }

    fn trigger_saves_discovery(&mut self, ctx: &Context) {
        let (stx, srx) = mpsc::channel();
        let roots = self.custom_roots.clone();
        let ctx_bg = ctx.clone();
        self.saves_rx = Some(srx);
        self.is_discovering_saves = true;
        thread::spawn(move || {
            let found = discover_launcher_saves(&roots);
            let _ = stx.send(found);
            ctx_bg.request_repaint();
        });
    }

    fn register_custom_root(&mut self, dir: &std::path::Path) {
        if !dir.is_dir() {
            return;
        }
        let target = dir.to_string_lossy();
        self.custom_roots
            .retain(|existing| !existing.to_string_lossy().eq_ignore_ascii_case(&target));
        self.custom_roots.insert(0, dir.to_path_buf());
        self.custom_roots.truncate(MAX_CUSTOM_ROOTS);
        save_custom_roots(&self.custom_roots);
    }

    fn add_launcher_folder(&mut self, ctx: &Context, now: f64) {
        let picked = rfd::FileDialog::new().pick_folder();
        crate::trim_process_memory();
        let Some(dir) = picked else {
            return;
        };
        if dir.join("level.dat").is_file() {
            self.start_scan_path(dir, ctx.clone());
            return;
        }
        let found = discover_saves_in_dir(&dir);
        if found.is_empty() {
            self.set_notice("No world saves (level.dat) found inside that folder.", now);
            return;
        }
        self.register_custom_root(&dir);
        self.trigger_saves_discovery(ctx);
        let count = found.len();
        self.detected_saves = found;
        self.set_notice(format!("Located {count} world saves."), now);
    }

    fn set_tone(&mut self, next: PreviewTone) {
        if self.tone != next {
            self.tone = next;
            save_tone_pref(next);
        }
    }

    fn set_proxy_url(&mut self, url: String) {
        let clean = url.trim().to_string();
        self.proxy_url = clean;
        save_proxy_pref(&self.proxy_url);
    }

    fn record_recent_world(&mut self, meta: &ScanMetadata, mod_count: usize) {
        let Some(ref path) = self.active_scan_path else {
            return;
        };
        let path_str = path.to_string_lossy().to_string();
        let entry = RecentWorldEntry {
            path: path_str.clone(),
            level_name: meta.level_name.clone(),
            folder_name: meta.folder_name.clone(),
            mc_version: meta.mc_version.clone(),
            loader: meta.loader.clone(),
            mod_count,
        };
        self.recent_worlds
            .retain(|existing| !existing.path.eq_ignore_ascii_case(&path_str));
        self.recent_worlds.insert(0, entry);
        self.recent_worlds.truncate(MAX_RECENT_WORLDS);
        save_recent_worlds(&self.recent_worlds);
    }

    fn remove_recent_world(&mut self, idx: usize) {
        if idx < self.recent_worlds.len() {
            self.recent_worlds.remove(idx);
            save_recent_worlds(&self.recent_worlds);
            if self.recent_worlds.is_empty() {
                self.recent_menu_open = false;
            }
        }
    }

    fn clear_recent_worlds(&mut self) {
        self.recent_worlds.clear();
        self.recent_menu_open = false;
        save_recent_worlds(&self.recent_worlds);
    }

    fn open_recent_world(&mut self, idx: usize, ctx: &Context, now: f64) {
        let Some(entry) = self.recent_worlds.get(idx).cloned() else {
            return;
        };
        let p = PathBuf::from(&entry.path);
        if !p.exists() {
            self.remove_recent_world(idx);
            self.set_notice("Saved world path no longer exists on disk.", now);
            return;
        }
        self.recent_menu_open = false;
        self.start_scan_path(p, ctx.clone());
    }

    fn set_notice(&mut self, msg: impl Into<String>, now: f64) {
        self.notice = Some((msg.into(), now + 3.2));
    }

    fn run_resolve_worker(
        work_items: Vec<(usize, String)>,
        proxy: String,
        cancel_bg: Arc<AtomicBool>,
        tx: Sender<WorkerMsg>,
        ctx: Context,
    ) {
        let total = work_items.len();
        if total == 0 {
            let _ = tx.send(WorkerMsg::ResolveComplete);
            ctx.request_repaint();
            return;
        }

        let mut cache = load_lookup_cache();
        let mut cached_mr_updates: Vec<(usize, String, ResolvedLink)> = Vec::new();
        let mut uncached_items: Vec<(usize, String)> = Vec::new();
        let mut done_so_far = 0usize;
        let has_proxy = !proxy.trim().is_empty();

        for (idx, id) in work_items {
            if let Some(mr_link) = cache.get_modrinth(&id) {
                let title = mr_link.title.clone();
                cached_mr_updates.push((idx, title, mr_link));
                done_so_far += 1;
            } else if has_proxy {
                if let Some(cf_link) = cache.get_curseforge(&id) {
                    done_so_far += 1;
                    let _ = tx.send(WorkerMsg::ModResolved {
                        index: idx,
                        display_name: cf_link.title.clone(),
                        modrinth: None,
                        curseforge: Some(cf_link),
                        done: done_so_far,
                        total,
                    });
                } else {
                    uncached_items.push((idx, id));
                }
            } else {
                uncached_items.push((idx, id));
            }
        }

        if !cached_mr_updates.is_empty() {
            let _ = tx.send(WorkerMsg::BatchResolved {
                updates: cached_mr_updates,
                done: done_so_far,
                total,
            });
            ctx.request_repaint();
        }

        if cancel_bg.load(Ordering::Relaxed) || uncached_items.is_empty() {
            if !cancel_bg.load(Ordering::Relaxed) {
                let _ = tx.send(WorkerMsg::ResolveComplete);
                ctx.request_repaint();
            }
            return;
        }

        let agent = make_agent();
        let batch_ids: Vec<String> = uncached_items.iter().map(|(_, id)| id.clone()).collect();
        let mut batch_map = resolve_modrinth_batch(&agent, &batch_ids);

        let mut matched_updates: Vec<(usize, String, ResolvedLink)> = Vec::new();
        let mut misses: Vec<(usize, String)> = Vec::new();
        for (idx, id) in uncached_items {
            if let Some(link) = batch_map.remove(&id) {
                cache.insert_modrinth(&id, &link);
                let title = link.title.clone();
                matched_updates.push((idx, title, link));
            } else {
                misses.push((idx, id));
            }
        }

        let done_counter = AtomicUsize::new(done_so_far + matched_updates.len());
        if !matched_updates.is_empty() {
            let _ = tx.send(WorkerMsg::BatchResolved {
                updates: matched_updates,
                done: done_counter.load(Ordering::Relaxed),
                total,
            });
            ctx.request_repaint();
        }

        if cancel_bg.load(Ordering::Relaxed) {
            if cache.is_dirty() {
                save_lookup_cache(&cache);
            }
            return;
        }

        if !misses.is_empty() {
            let tx_lock = Mutex::new(tx.clone());
            let new_cache_hits: Mutex<Vec<(bool, String, ResolvedLink)>> = Mutex::new(Vec::new());
            let resolve_one = |&(idx, ref id): &(usize, String)| {
                if cancel_bg.load(Ordering::Relaxed) {
                    return;
                }
                let modrinth = resolve_modrinth_search(&agent, id);
                let mut curseforge = None;
                let mut display_name = String::new();
                if let Some(ref mr) = modrinth {
                    display_name = mr.title.clone();
                    if let Ok(mut guard) = new_cache_hits.lock() {
                        guard.push((false, id.clone(), mr.clone()));
                    }
                } else if has_proxy {
                    curseforge = resolve_curseforge_proxy(&agent, &proxy, id);
                    if let Some(ref cf) = curseforge {
                        display_name = cf.title.clone();
                        if let Ok(mut guard) = new_cache_hits.lock() {
                            guard.push((true, id.clone(), cf.clone()));
                        }
                    }
                }
                let done = done_counter.fetch_add(1, Ordering::Relaxed) + 1;
                if let Ok(guard) = tx_lock.lock() {
                    let _ = guard.send(WorkerMsg::ModResolved {
                        index: idx,
                        display_name,
                        modrinth,
                        curseforge,
                        done,
                        total,
                    });
                }
                if done % 4 == 0 || done == total {
                    ctx.request_repaint();
                }
            };

            if let Ok(pool) = rayon::ThreadPoolBuilder::new().num_threads(3).build() {
                pool.install(|| {
                    misses.par_iter().for_each(resolve_one);
                });
            } else {
                misses.iter().for_each(resolve_one);
            }

            if let Ok(hits) = new_cache_hits.into_inner() {
                for (is_cf, id, link) in hits {
                    if is_cf {
                        cache.insert_curseforge(&id, &link);
                    } else {
                        cache.insert_modrinth(&id, &link);
                    }
                }
            }
        }

        if cache.is_dirty() {
            save_lookup_cache(&cache);
        }

        if !cancel_bg.load(Ordering::Relaxed) {
            let _ = tx.send(WorkerMsg::ResolveComplete);
            ctx.request_repaint();
        }
    }

    fn start_scan_path(&mut self, mut path: PathBuf, ctx: Context) {
        if path.is_dir() && !path.join("level.dat").is_file() {
            let found = discover_saves_in_dir(&path);
            if found.len() == 1 {
                path = found[0].path.clone();
            } else if found.len() > 1 {
                self.register_custom_root(&path);
                let count = found.len();
                self.detected_saves = found;
                self.trigger_saves_discovery(&ctx);
                self.saves_menu_open = self.metadata.is_some();
                self.recent_menu_open = false;
                self.status_line = format!("Located {count} world saves — select one to scan.");
                return;
            } else {
                self.error_message = Some(
                    "Selected folder does not contain a level.dat save or recognized launcher saves.".into(),
                );
                self.metadata = None;
                self.mods.clear();
                self.status_line = "No world saves found in folder.".into();
                return;
            }
        }

        let (tx, rx) = mpsc::channel();
        let cancel = Arc::new(AtomicBool::new(false));
        let cancel_bg = cancel.clone();
        let proxy = self.proxy_url.clone();
        self.active_scan_path = Some(path.clone());
        self.rx = Some(rx);
        self.cancel_flag = Some(cancel);
        self.is_scanning = true;
        self.show_proxy = false;
        self.recent_menu_open = false;
        self.saves_menu_open = false;
        self.menu = None;
        self.error_message = None;
        self.selected_ids.clear();
        self.focused_id = None;
        self.only_focused = false;
        self.card_heights.clear();
        self.status_line = format!("Scanning {}...", path.display());

        thread::spawn(move || {
            let tx_prog = Mutex::new(tx.clone());
            let ctx_prog = ctx.clone();
            let res = scan_path(&path, &move |p| {
                if let Ok(guard) = tx_prog.lock() {
                    let _ = guard.send(WorkerMsg::Progress(p));
                }
                ctx_prog.request_repaint();
            });
            if cancel_bg.load(Ordering::Relaxed) {
                return;
            }
            match res {
                Ok(scan) => {
                    let mods: Vec<ResolvedMod> = scan
                        .mods
                        .into_iter()
                        .map(ResolvedMod::from_detected)
                        .collect();
                    // Extract only (index, id) pairs before moving `mods` to the UI thread.
                    let work_items: Vec<(usize, String)> = mods
                        .iter()
                        .enumerate()
                        .map(|(i, m)| (i, m.id.clone()))
                        .collect();
                    let _ = tx.send(WorkerMsg::ScanDone {
                        metadata: scan.metadata,
                        mods,
                    });
                    ctx.request_repaint();
                    Self::run_resolve_worker(work_items, proxy, cancel_bg, tx, ctx);
                }
                Err(err) => {
                    let _ = tx.send(WorkerMsg::Error(err));
                    ctx.request_repaint();
                }
            }
        });
    }

    fn resolve_current(&mut self, ctx: Context) {
        if self.mods.is_empty() {
            return;
        }
        let (tx, rx) = mpsc::channel();
        let cancel = Arc::new(AtomicBool::new(false));
        let cancel_bg = cancel.clone();
        let mut work_items: Vec<(usize, String)> = self
            .mods
            .iter()
            .enumerate()
            .filter(|(_, m)| m.modrinth.is_none())
            .map(|(i, m)| (i, m.id.clone()))
            .collect();
        if work_items.is_empty() {
            work_items = self
                .mods
                .iter()
                .enumerate()
                .map(|(i, m)| (i, m.id.clone()))
                .collect();
        }
        let proxy = self.proxy_url.clone();
        self.rx = Some(rx);
        self.cancel_flag = Some(cancel);
        self.is_scanning = true;
        self.status_line = "Resolving mod metadata from Modrinth...".into();

        thread::spawn(move || {
            Self::run_resolve_worker(work_items, proxy, cancel_bg, tx, ctx);
        });
    }

    fn cancel_scan(&mut self) {
        if let Some(flag) = self.cancel_flag.take() {
            flag.store(true, Ordering::Relaxed);
        }
        self.rx = None;
        self.is_scanning = false;
        self.status_line = "Scan cancelled.".into();
        crate::trim_process_memory();
    }

    fn pick_folder_and_scan(&mut self, ctx: &Context) {
        let picked = rfd::FileDialog::new().pick_folder();
        crate::trim_process_memory();
        if let Some(dir) = picked {
            self.start_scan_path(dir, ctx.clone());
        }
    }

    fn pick_zip_and_scan(&mut self, ctx: &Context) {
        let picked = rfd::FileDialog::new()
            .add_filter("ZIP Archive", &["zip"])
            .pick_file();
        crate::trim_process_memory();
        if let Some(file) = picked {
            self.start_scan_path(file, ctx.clone());
        }
    }

    fn poll_worker(&mut self, now: f64, ctx: &Context) {
        if let Some(srx) = self.saves_rx.take() {
            if let Ok(found) = srx.try_recv() {
                self.detected_saves = found;
                self.is_discovering_saves = false;
            } else {
                self.saves_rx = Some(srx);
            }
        }
        let mut finished = false;
        if let Some(rx) = self.rx.take() {
            while let Ok(msg) = rx.try_recv() {
                match msg {
                    WorkerMsg::Progress(p) => {
                        self.status_line = p.message.clone();
                        self.last_progress = p;
                    }
                    WorkerMsg::ScanDone { metadata, mods } => {
                        self.status_line = format!(
                            "Scanned {} chunks in {}ms — resolving {} mods...",
                            metadata.total_chunks_scanned,
                            metadata.elapsed_ms,
                            mods.len()
                        );
                        self.last_progress = ScanProgress {
                            stage: "resolving".into(),
                            message: self.status_line.clone(),
                            files_done: metadata.total_mca_files,
                            files_total: metadata.total_mca_files,
                            chunks_scanned: metadata.total_chunks_scanned,
                            elapsed_ms: metadata.elapsed_ms,
                        };
                        let mod_count = mods.len();
                        self.record_recent_world(&metadata, mod_count);
                        self.metadata = Some(metadata);
                        self.mods = mods;
                        self.card_heights.clear();
                        crate::trim_process_memory();
                    }
                    WorkerMsg::BatchResolved {
                        updates,
                        done,
                        total,
                    } => {
                        for (index, title, link) in updates {
                            if let Some(slot) = self.mods.get_mut(index) {
                                slot.display_name = title;
                                slot.modrinth = Some(link);
                            }
                        }
                        self.card_heights.clear();
                        self.status_line = format!("Resolved {done}/{total} mods...");
                        self.last_progress.stage = "resolving".into();
                        self.last_progress.message = self.status_line.clone();
                        self.last_progress.files_done = done;
                        self.last_progress.files_total = total;
                    }
                    WorkerMsg::ModResolved {
                        index,
                        display_name,
                        modrinth,
                        curseforge,
                        done,
                        total,
                    } => {
                        if let Some(slot) = self.mods.get_mut(index) {
                            if !display_name.is_empty() {
                                slot.display_name = display_name;
                            }
                            if modrinth.is_some() {
                                slot.modrinth = modrinth;
                                self.card_heights.remove(&slot.id);
                            }
                            if curseforge.is_some() {
                                slot.curseforge = curseforge;
                                self.card_heights.remove(&slot.id);
                            }
                        }
                        self.status_line = format!("Resolved {done}/{total} mods...");
                        self.last_progress.stage = "resolving".into();
                        self.last_progress.message = self.status_line.clone();
                        self.last_progress.files_done = done;
                        self.last_progress.files_total = total;
                    }
                    WorkerMsg::ResolveComplete => {
                        self.is_scanning = false;
                        self.card_heights.clear();
                        self.card_heights.shrink_to_fit();
                        self.mods.shrink_to_fit();
                        self.status_line = format!("Done — {} mods indexed locally.", self.mods.len());
                        self.last_progress.stage = "done".into();
                        self.last_progress.message = self.status_line.clone();
                        crate::trim_process_memory();
                        self.idle_trim_at = Some(now + 1.2);
                        ctx.request_repaint_after(std::time::Duration::from_millis(1250));
                        finished = true;
                    }
                    WorkerMsg::Error(err) => {
                        self.is_scanning = false;
                        self.metadata = None;
                        self.mods.clear();
                        self.card_heights.clear();
                        self.error_message = Some(err.clone());
                        self.status_line = format!("Error: {err}");
                        crate::trim_process_memory();
                        finished = true;
                    }
                }
            }
            if finished {
                self.cancel_flag = None;
            } else {
                self.rx = Some(rx);
            }
        }
    }

    fn visible_mod_indices(&self) -> Vec<usize> {
        let q = self.search.trim().to_ascii_lowercase();
        self.mods
            .iter()
            .enumerate()
            .filter(|(_, m)| {
                if self.hide_client_only && m.is_client_only {
                    return false;
                }
                if !self.bucket_filter.matches(m.bucket) {
                    return false;
                }
                if q.is_empty() {
                    return true;
                }
                m.id.to_ascii_lowercase().contains(&q)
                    || m.display_name.to_ascii_lowercase().contains(&q)
                    || m.evidence.iter().any(|ev| {
                        ev.location.to_ascii_lowercase().contains(&q)
                            || ev.samples.iter().any(|s| s.to_ascii_lowercase().contains(&q))
                    })
            })
            .map(|(i, _)| i)
            .collect()
    }

    fn export_report(&mut self, fmt: BatchFormat, only_selected: bool, now: f64) {
        let Some(ref meta) = self.metadata else {
            return;
        };
        let visible = self.visible_mod_indices();
        let target: Vec<ResolvedMod> = if only_selected && !self.selected_ids.is_empty() {
            visible
                .iter()
                .map(|&i| self.mods[i].clone())
                .filter(|m| self.selected_ids.contains(&m.id))
                .collect()
        } else {
            visible.iter().map(|&i| self.mods[i].clone()).collect()
        };
        if target.is_empty() {
            return;
        }
        let raw_name = if meta.folder_name.trim().is_empty() {
            meta.level_name.as_str()
        } else {
            meta.folder_name.as_str()
        };
        let slug = slugify(raw_name);
        let base = if slug.is_empty() {
            "indexa-mods".to_string()
        } else {
            format!("{slug}-mods")
        };
        let filename = format!("{base}.{}", fmt.ext());
        let content = match fmt {
            BatchFormat::Markdown => build_markdown_report(meta, &target),
            BatchFormat::Json => build_json_report(meta, &target).unwrap_or_default(),
            BatchFormat::Csv => build_csv_report(&target),
        };
        let saved = rfd::FileDialog::new().set_file_name(&filename).save_file();
        crate::trim_process_memory();
        if let Some(save_path) = saved {
            match fs::write(&save_path, content) {
                Ok(_) => self.set_notice(
                    format!("Exported {} mods as {}.", target.len(), fmt.label().to_uppercase()),
                    now,
                ),
                Err(e) => self.set_notice(format!("Save failed: {e}"), now),
            }
        }
    }

    fn execute_menu_action(&mut self, action: ContextAction, ctx: &Context, now: f64) {
        match action {
            ContextAction::ExportMarkdown => self.export_report(BatchFormat::Markdown, true, now),
            ContextAction::ToggleTone => {
                let next = match self.tone {
                    PreviewTone::Light => PreviewTone::Dark,
                    PreviewTone::Dark => PreviewTone::Light,
                };
                self.set_tone(next);
            }
            ContextAction::ToggleHideClientOnly => {
                self.hide_client_only = !self.hide_client_only;
            }
            ContextAction::BrowseFolder => self.pick_folder_and_scan(ctx),
            ContextAction::ImportZip => self.pick_zip_and_scan(ctx),
            ContextAction::OpenProxy => {
                self.proxy_draft = self.proxy_url.clone();
                self.cache_notice = Some(Self::format_cache_notice());
                self.saves_menu_open = false;
                self.recent_menu_open = false;
                self.show_proxy = true;
            }
            ContextAction::FocusMod(id) => {
                self.focused_id = Some(id.clone());
                if !self.only_focused {
                    self.scroll_to_mod = Some(id);
                }
            }
            ContextAction::ToggleSelectMod(id) => {
                if !self.selected_ids.remove(&id) {
                    self.selected_ids.insert(id);
                }
            }
            ContextAction::CopyText(text) => {
                ctx.output_mut(|o| o.copied_text = text);
            }
            ContextAction::OpenUrl(url) => {
                let _ = open::that(url);
            }
        }
    }

    fn open_global_context_menu(&mut self, pos: Pos2) {
        let mut items = Vec::new();
        if self.metadata.is_some() {
            items.push(MenuItem::Action {
                label: "Export Markdown".into(),
                hint: None,
                checked: false,
                disabled: self.mods.is_empty(),
                action: ContextAction::ExportMarkdown,
            });
            items.push(MenuItem::Separator);
            items.push(MenuItem::Action {
                label: if self.tone == PreviewTone::Light {
                    "Switch to Dark View".into()
                } else {
                    "Switch to Light View".into()
                },
                hint: None,
                checked: false,
                disabled: false,
                action: ContextAction::ToggleTone,
            });
            items.push(MenuItem::Separator);
        }
        items.push(MenuItem::Action {
            label: "Hide Client-Only".into(),
            hint: None,
            checked: self.hide_client_only,
            disabled: false,
            action: ContextAction::ToggleHideClientOnly,
        });
        items.push(MenuItem::Separator);
        items.push(MenuItem::Action {
            label: "Browse Folder…".into(),
            hint: None,
            checked: false,
            disabled: false,
            action: ContextAction::BrowseFolder,
        });
        items.push(MenuItem::Action {
            label: "Import .zip…".into(),
            hint: None,
            checked: false,
            disabled: false,
            action: ContextAction::ImportZip,
        });
        items.push(MenuItem::Action {
            label: "Proxy Settings…".into(),
            hint: None,
            checked: false,
            disabled: false,
            action: ContextAction::OpenProxy,
        });
        self.menu = Some(OpenMenu { pos, items });
    }

    fn open_mod_context_menu(&mut self, pos: Pos2, m: &ResolvedMod) {
        let is_sel = self.selected_ids.contains(&m.id);
        let items = vec![
            MenuItem::Action {
                label: "Focus Mod Card".into(),
                hint: None,
                checked: false,
                disabled: false,
                action: ContextAction::FocusMod(m.id.clone()),
            },
            MenuItem::Action {
                label: if is_sel {
                    "Deselect from Export".into()
                } else {
                    "Select for Export".into()
                },
                hint: None,
                checked: false,
                disabled: false,
                action: ContextAction::ToggleSelectMod(m.id.clone()),
            },
            MenuItem::Separator,
            MenuItem::Action {
                label: "Copy Mod ID".into(),
                hint: None,
                checked: false,
                disabled: false,
                action: ContextAction::CopyText(m.id.clone()),
            },
            MenuItem::Action {
                label: "Copy Modrinth URL".into(),
                hint: None,
                checked: false,
                disabled: m.modrinth.is_none(),
                action: m
                    .modrinth
                    .as_ref()
                    .map(|l| ContextAction::CopyText(l.url.clone()))
                    .unwrap_or_else(|| ContextAction::CopyText(String::new())),
            },
            MenuItem::Action {
                label: "Open Modrinth".into(),
                hint: None,
                checked: false,
                disabled: m.modrinth.is_none(),
                action: m
                    .modrinth
                    .as_ref()
                    .map(|l| ContextAction::OpenUrl(l.url.clone()))
                    .unwrap_or_else(|| ContextAction::CopyText(String::new())),
            },
            MenuItem::Action {
                label: "Copy CurseForge URL".into(),
                hint: None,
                checked: false,
                disabled: m.curseforge.is_none(),
                action: m
                    .curseforge
                    .as_ref()
                    .map(|l| ContextAction::CopyText(l.url.clone()))
                    .unwrap_or_else(|| ContextAction::CopyText(String::new())),
            },
            MenuItem::Action {
                label: "Open CurseForge".into(),
                hint: None,
                checked: false,
                disabled: m.curseforge.is_none(),
                action: m
                    .curseforge
                    .as_ref()
                    .map(|l| ContextAction::OpenUrl(l.url.clone()))
                    .unwrap_or_else(|| ContextAction::CopyText(String::new())),
            },
        ];
        self.menu = Some(OpenMenu { pos, items });
    }

    fn render_workspace(&mut self, ctx: &Context, now: f64) {
        let is_hovering_drag = ctx.input(|i| !i.raw.hovered_files.is_empty());
        let visible_indices = self.visible_mod_indices();
        let client_count = self.mods.iter().filter(|m| m.is_client_only).count();
        let selected_visible_count = visible_indices
            .iter()
            .filter(|&&i| self.selected_ids.contains(&self.mods[i].id))
            .count();
        let export_count = if selected_visible_count > 0 {
            selected_visible_count
        } else {
            visible_indices.len()
        };
        let all_visible_selected =
            !visible_indices.is_empty() && selected_visible_count == visible_indices.len();

        let outer_border = if is_hovering_drag { C_WHITE } else { C_N800 };

        CentralPanel::default()
            .frame(Frame::none().fill(C_BLACK).inner_margin(Margin::same(8.0_f32)))
            .show(ctx, |ui| {
                let shell_rect = snap_rect(ui.available_rect_before_wrap());
                let shell_inner = shell_rect.shrink(1.0_f32);
                ui.painter().rect_filled(shell_rect, Rounding::ZERO, C_BLACK);
                stroke_inside(ui.painter(), shell_rect, outer_border);

                ui.allocate_new_ui(UiBuilder::new().max_rect(shell_inner), |ui| {
                    ui.spacing_mut().item_spacing = Vec2::ZERO;

                    // ===== HEADER (h=48, px=20) =====
                    let header_h = 48.0_f32;
                    let (header_rect, _) = ui.allocate_exact_size(
                        Vec2::new(shell_inner.width(), header_h),
                        Sense::hover(),
                    );
                    ui.painter().rect_filled(header_rect, Rounding::ZERO, C_BLACK);
                    ui.painter().line_segment(
                        [
                            Pos2::new(header_rect.left(), header_rect.bottom()),
                            Pos2::new(header_rect.right(), header_rect.bottom()),
                        ],
                        stroke1(C_N800),
                    );
                    ui.allocate_new_ui(
                        UiBuilder::new().max_rect(header_rect.shrink2(Vec2::new(20.0_f32, 0.0_f32))),
                        |ui| {
                            ui.horizontal_centered(|ui| {
                                ui.spacing_mut().item_spacing.x = 12.0_f32;
                                // Editorial serif wordmark
                                let brand_g = ui.painter().layout_no_wrap(
                                    "Indexa".into(),
                                    editorial_font(24.0_f32),
                                    C_WHITE,
                                );
                                let (brand_r, _) = ui.allocate_exact_size(
                                    Vec2::new(brand_g.size().x + 2.0_f32, 32.0_f32),
                                    Sense::hover(),
                                );
                                ui.painter().text(
                                    Pos2::new(brand_r.left(), snap(brand_r.center().y) - 1.0_f32),
                                    Align2::LEFT_CENTER,
                                    "Indexa",
                                    editorial_font(24.0_f32),
                                    C_WHITE,
                                );

                                // Vertical divider
                                let (div_r, _) = ui.allocate_exact_size(Vec2::new(1.0_f32, 18.0_f32), Sense::hover());
                                let dx = snap(div_r.center().x) + 0.5_f32;
                                ui.painter().line_segment(
                                    [Pos2::new(dx, snap(div_r.top())), Pos2::new(dx, snap(div_r.bottom()))],
                                    stroke1(C_N800),
                                );

                                // Proxy link with gear icon
                                let plabel = if self.proxy_url.is_empty() { "Proxy" } else { "Proxy Set" };
                                let p_g = ui.painter().layout_no_wrap(plabel.into(), sans_font(11.0_f32), C_N400);
                                let (p_r, p_resp) = ui.allocate_exact_size(
                                    Vec2::new(p_g.size().x + 17.0_f32, 24.0_f32),
                                    Sense::click(),
                                );
                                if p_resp.hovered() {
                                    ui.ctx().set_cursor_icon(CursorIcon::PointingHand);
                                }
                                let pcol = if p_resp.hovered() { C_WHITE } else { C_N400 };
                                let pcy = snap(p_r.center().y);
                                draw_gear_icon(ui.painter(), Pos2::new(p_r.left() + 6.0_f32, pcy), pcol);
                                paint_text_vcentered(
                                    ui.painter(),
                                    p_r.left() + 17.0_f32,
                                    pcy,
                                    Align::Min,
                                    plabel,
                                    sans_font(11.0_f32),
                                    pcol,
                                );
                                if p_resp.clicked() {
                                    self.proxy_draft = self.proxy_url.clone();
                                    self.cache_notice = Some(Self::format_cache_notice());
                                    self.recent_menu_open = false;
                                    self.saves_menu_open = false;
                                    self.show_proxy = true;
                                }

                                // Autofound Saves link with folder icon
                                let slabel = if !self.detected_saves.is_empty() {
                                    format!("Saves ({})", self.detected_saves.len())
                                } else if self.is_discovering_saves {
                                    "Saves…".into()
                                } else {
                                    "Saves".into()
                                };
                                let s_g = ui.painter().layout_no_wrap(
                                    slabel.clone(),
                                    sans_font(11.0_f32),
                                    C_N400,
                                );
                                let (s_r, s_resp) = ui.allocate_exact_size(
                                    Vec2::new(s_g.size().x + 17.0_f32, 24.0_f32),
                                    Sense::click(),
                                );
                                self.saves_anchor_pos =
                                    Some(Pos2::new(s_r.left(), s_r.bottom() + 6.0_f32));
                                if s_resp.hovered() {
                                    ui.ctx().set_cursor_icon(CursorIcon::PointingHand);
                                }
                                let scol = if self.saves_menu_open || s_resp.hovered() {
                                    C_WHITE
                                } else {
                                    C_N400
                                };
                                let scy = snap(s_r.center().y);
                                draw_folder_icon(
                                    ui.painter(),
                                    Rect::from_center_size(
                                        Pos2::new(s_r.left() + 6.0_f32, scy),
                                        Vec2::splat(11.0_f32),
                                    ),
                                    scol,
                                );
                                paint_text_vcentered(
                                    ui.painter(),
                                    s_r.left() + 17.0_f32,
                                    scy,
                                    Align::Min,
                                    slabel.as_str(),
                                    sans_font(11.0_f32),
                                    scol,
                                );
                                if s_resp.clicked() {
                                    self.saves_menu_open = !self.saves_menu_open;
                                    self.recent_menu_open = false;
                                }

                                // Recent Worlds link with history icon
                                if !self.recent_worlds.is_empty() {
                                    let rlabel = format!("Recent ({})", self.recent_worlds.len());
                                    let r_g = ui.painter().layout_no_wrap(
                                        rlabel.clone(),
                                        sans_font(11.0_f32),
                                        C_N400,
                                    );
                                    let (r_r, r_resp) = ui.allocate_exact_size(
                                        Vec2::new(r_g.size().x + 17.0_f32, 24.0_f32),
                                        Sense::click(),
                                    );
                                    self.recent_anchor_pos =
                                        Some(Pos2::new(r_r.left(), r_r.bottom() + 6.0_f32));
                                    if r_resp.hovered() {
                                        ui.ctx().set_cursor_icon(CursorIcon::PointingHand);
                                    }
                                    let rcol = if self.recent_menu_open || r_resp.hovered() {
                                        C_WHITE
                                    } else {
                                        C_N400
                                    };
                                    let rcy = snap(r_r.center().y);
                                    draw_history_icon(
                                        ui.painter(),
                                        Pos2::new(r_r.left() + 6.0_f32, rcy),
                                        rcol,
                                    );
                                    paint_text_vcentered(
                                        ui.painter(),
                                        r_r.left() + 17.0_f32,
                                        rcy,
                                        Align::Min,
                                        rlabel.as_str(),
                                        sans_font(11.0_f32),
                                        rcol,
                                    );
                                    if r_resp.clicked() {
                                        self.recent_menu_open = !self.recent_menu_open;
                                        self.saves_menu_open = false;
                                    }
                                }

                                // Right-aligned controls
                                ui.with_layout(Layout::right_to_left(Align::Center), |ui| {
                                    ui.spacing_mut().item_spacing.x = 6.0_f32;
                                    let can_export = self.metadata.is_some() && !visible_indices.is_empty();
                                    if sharp_button(
                                        ui,
                                        "Export Markdown",
                                        32.0_f32,
                                        12.0_f32,
                                        sans_font(12.0_f32),
                                        BtnStyle::PrimaryWhite,
                                        BtnIcon::File,
                                        can_export,
                                        None,
                                    )
                                    .clicked()
                                    {
                                        self.export_report(BatchFormat::Markdown, true, now);
                                    }

                                    sharp_checkbox(
                                        ui,
                                        &mut self.hide_client_only,
                                        Some(&format!("Hide Client-Only ({client_count})")),
                                        true,
                                        false,
                                        true,
                                    );

                                    if sharp_button(
                                        ui,
                                        ".zip",
                                        32.0_f32,
                                        10.0_f32,
                                        sans_font(12.0_f32),
                                        BtnStyle::Subtle,
                                        BtnIcon::Download,
                                        true,
                                        None,
                                    )
                                    .clicked()
                                    {
                                        self.pick_zip_and_scan(ctx);
                                    }

                                    if sharp_button(
                                        ui,
                                        "Browse Folder",
                                        32.0_f32,
                                        10.0_f32,
                                        sans_font(12.0_f32),
                                        BtnStyle::Subtle,
                                        BtnIcon::Folder,
                                        true,
                                        None,
                                    )
                                    .clicked()
                                    {
                                        self.pick_folder_and_scan(ctx);
                                    }

                                    if self.is_scanning {
                                        if sharp_button(
                                            ui,
                                            "Cancel Scan",
                                            32.0_f32,
                                            10.0_f32,
                                            sans_font(12.0_f32),
                                            BtnStyle::OutlineInvert,
                                            BtnIcon::Close,
                                            true,
                                            None,
                                        )
                                        .clicked()
                                        {
                                            self.cancel_scan();
                                        }
                                    } else if self.metadata.is_some()
                                        && sharp_button(
                                            ui,
                                            "Re-resolve",
                                            32.0_f32,
                                            10.0_f32,
                                            sans_font(12.0_f32),
                                            BtnStyle::Subtle,
                                            BtnIcon::Refresh,
                                            true,
                                            None,
                                        )
                                        .clicked()
                                    {
                                        self.resolve_current(ctx.clone());
                                    }
                                });
                            });
                        },
                    );

                    // ===== FOOTER GEOMETRY =====
                    let footer_detail_h = if self.footer_expanded { 32.0_f32 } else { 0.0_f32 };
                    let footer_bar_h = 28.0_f32;
                    let footer_h = footer_detail_h + footer_bar_h;
                    let body_h = (shell_inner.height() - header_h - footer_h).max(120.0_f32);
                    let body_rect = Rect::from_min_size(
                        Pos2::new(shell_inner.left(), header_rect.bottom()),
                        Vec2::new(shell_inner.width(), body_h),
                    );

                    // ===== SPLIT BODY =====
                    let max_side = (body_rect.width() - 340.0_f32).clamp(250.0_f32, 540.0_f32);
                    self.sidebar_width = self.sidebar_width.clamp(250.0_f32, max_side);
                    let sidebar_rect = Rect::from_min_size(
                        body_rect.min,
                        Vec2::new(self.sidebar_width, body_rect.height()),
                    );
                    let splitter_rect = Rect::from_min_size(
                        Pos2::new(sidebar_rect.right() - 2.0_f32, body_rect.top()),
                        Vec2::new(5.0_f32, body_rect.height()),
                    );
                    let main_rect = Rect::from_min_max(
                        Pos2::new(sidebar_rect.right() + 1.0_f32, body_rect.top()),
                        body_rect.max,
                    );

                    // Left Sidebar border line
                    let sx = snap(sidebar_rect.right()) + 0.5_f32;
                    ui.painter().line_segment(
                        [Pos2::new(sx, sidebar_rect.top()), Pos2::new(sx, sidebar_rect.bottom())],
                        stroke1(C_N800),
                    );

                    // Sidebar content
                    self.render_sidebar(
                        ui,
                        sidebar_rect,
                        &visible_indices,
                        selected_visible_count,
                        export_count,
                        all_visible_selected,
                        ctx,
                        now,
                    );

                    // Right Main Panel content
                    self.render_main_panel(ui, main_rect, &visible_indices, ctx, now);

                    // Resizable splitter interaction
                    let split_resp = ui.interact(splitter_rect, Id::new("pane_splitter"), Sense::drag());
                    if split_resp.hovered() || self.is_resizing {
                        ui.ctx().set_cursor_icon(CursorIcon::ResizeHorizontal);
                        ui.painter().line_segment(
                            [Pos2::new(sx, body_rect.top()), Pos2::new(sx, body_rect.bottom())],
                            stroke1(C_N500),
                        );
                    }
                    if split_resp.drag_started() {
                        self.is_resizing = true;
                    }
                    if self.is_resizing {
                        if let Some(pos) = ctx.input(|i| i.pointer.interact_pos()) {
                            self.sidebar_width = (pos.x - body_rect.left()).clamp(250.0_f32, max_side);
                        }
                        if !ctx.input(|i| i.pointer.primary_down()) {
                            self.is_resizing = false;
                        }
                    }

                    // ===== FOOTER =====
                    let footer_rect = Rect::from_min_size(
                        Pos2::new(shell_inner.left(), body_rect.bottom()),
                        Vec2::new(shell_inner.width(), footer_h),
                    );
                    ui.painter().rect_filled(footer_rect, Rounding::ZERO, C_BLACK);
                    ui.painter().line_segment(
                        [
                            Pos2::new(footer_rect.left(), footer_rect.top()),
                            Pos2::new(footer_rect.right(), footer_rect.top()),
                        ],
                        stroke1(C_N800),
                    );
                    if self.footer_expanded {
                        let det_rect = Rect::from_min_size(
                            footer_rect.min,
                            Vec2::new(footer_rect.width(), footer_detail_h),
                        );
                        ui.painter().line_segment(
                            [
                                Pos2::new(det_rect.left(), det_rect.bottom()),
                                Pos2::new(det_rect.right(), det_rect.bottom()),
                            ],
                            stroke1(C_N900),
                        );
                        let be_count = self
                            .metadata
                            .as_ref()
                            .map(|m| m.total_block_entities_scanned)
                            .unwrap_or(0);
                        let proxy_lbl = if self.proxy_url.is_empty() {
                            "unset (Modrinth only)"
                        } else {
                            "configured"
                        };
                        ui.allocate_new_ui(
                            UiBuilder::new().max_rect(det_rect.shrink2(Vec2::new(16.0_f32, 0.0_f32))),
                            |ui| {
                                ui.horizontal_centered(|ui| {
                                    ui.spacing_mut().item_spacing.x = 20.0_f32;
                                    for item in [
                                        format!("Stage: {}", self.last_progress.stage),
                                        format!(
                                            "Files: {}/{}",
                                            self.last_progress.files_done,
                                            self.last_progress.files_total
                                        ),
                                        format!("Chunks: {}", self.last_progress.chunks_scanned),
                                        format!("Block Entities: {be_count}"),
                                        format!("Elapsed: {}ms", self.last_progress.elapsed_ms),
                                        format!("CurseForge Proxy: {proxy_lbl}"),
                                    ] {
                                        ui.label(
                                            RichText::new(item)
                                                .font(mono_font(11.0_f32))
                                                .color(C_N400),
                                        );
                                    }
                                });
                            },
                        );
                    }
                    let bar_rect = Rect::from_min_size(
                        Pos2::new(footer_rect.left(), footer_rect.top() + footer_detail_h),
                        Vec2::new(footer_rect.width(), footer_bar_h),
                    );
                    let notice_text = self.notice.as_ref().map(|(s, _)| s.as_str());
                    let status_text = if let Some(n) = notice_text {
                        n.to_string()
                    } else if let Some(ref meta) = self.metadata {
                        format!(
                            "{} · {} ({}) · {}",
                            meta.level_name, meta.mc_version, meta.loader, self.status_line
                        )
                    } else {
                        self.status_line.clone()
                    };
                    let status_color = if notice_text.is_some() { C_N200 } else { C_N500 };
                    paint_text_vcentered(
                        ui.painter(),
                        bar_rect.left() + 16.0_f32,
                        snap(bar_rect.center().y),
                        Align::Min,
                        status_text,
                        mono_font(10.5_f32),
                        status_color,
                    );
                    let chev_rect = Rect::from_center_size(
                        Pos2::new(bar_rect.right() - 20.0_f32, snap(bar_rect.center().y)),
                        Vec2::splat(22.0_f32),
                    );
                    let chev_resp = ui.interact(chev_rect, Id::new("footer_toggle"), Sense::click());
                    if chev_resp.hovered() {
                        ui.ctx().set_cursor_icon(CursorIcon::PointingHand);
                    }
                    draw_chevron_v(
                        ui.painter(),
                        chev_rect.center(),
                        10.0_f32,
                        !self.footer_expanded,
                        if chev_resp.hovered() { C_WHITE } else { C_N400 },
                    );
                    if chev_resp.clicked() {
                        self.footer_expanded = !self.footer_expanded;
                    }

                    // Drag-and-drop overlay
                    if is_hovering_drag {
                        ui.painter().rect_filled(
                            shell_inner,
                            Rounding::ZERO,
                            Color32::from_rgba_unmultiplied(0, 0, 0, 218),
                        );
                        stroke_inside(ui.painter(), shell_inner, C_WHITE);
                        draw_download_icon(
                            ui.painter(),
                            Rect::from_center_size(
                                Pos2::new(shell_inner.center().x, shell_inner.center().y - 26.0_f32),
                                Vec2::splat(24.0_f32),
                            ),
                            C_WHITE,
                        );
                        paint_text_vcentered(
                            ui.painter(),
                            shell_inner.center().x,
                            shell_inner.center().y + 2.0_f32,
                            Align::Center,
                            "Drop save folder or .zip archive",
                            sans_font(14.0_f32),
                            C_WHITE,
                        );
                        paint_text_vcentered(
                            ui.painter(),
                            shell_inner.center().x,
                            shell_inner.center().y + 24.0_f32,
                            Align::Center,
                            "Strict binary NBT & .mca scanning runs natively on your machine",
                            mono_font(11.0_f32),
                            C_N400,
                        );
                    }
                });
            });

        // Right-click empty area opens global context menu
        if ctx.input(|i| i.pointer.secondary_clicked()) && self.menu.is_none() {
            if let Some(pos) = ctx.input(|i| i.pointer.interact_pos()) {
                self.open_global_context_menu(pos);
            }
        }
    }

    #[allow(clippy::too_many_arguments)]
    fn render_sidebar(
        &mut self,
        ui: &mut Ui,
        rect: Rect,
        visible_indices: &[usize],
        selected_visible_count: usize,
        export_count: usize,
        all_visible_selected: bool,
        ctx: &Context,
        now: f64,
    ) {
        // Exact WorkspaceView.tsx heights: 10 + 32 + 8 + 28 + 10 = 88px
        let filter_h = 88.0_f32;
        let batch_h = if visible_indices.is_empty() { 0.0_f32 } else { 44.0_f32 };
        let filter_rect = Rect::from_min_size(rect.min, Vec2::new(rect.width(), filter_h));
        let list_rect = Rect::from_min_size(
            Pos2::new(rect.left(), filter_rect.bottom()),
            Vec2::new(rect.width(), (rect.height() - filter_h - batch_h).max(40.0_f32)),
        );

        // Filter box header
        let fy = snap(filter_rect.bottom()) - 0.5_f32;
        ui.painter().line_segment(
            [Pos2::new(filter_rect.left(), fy), Pos2::new(filter_rect.right(), fy)],
            stroke1(C_N800),
        );

        // Explicit manual Rect geometry: pad=10, search=32, gap=8, row=28, pad=10 (total=88px)
        let sr = snap_rect(Rect::from_min_size(
            Pos2::new(filter_rect.left() + 10.0_f32, filter_rect.top() + 10.0_f32),
            Vec2::new(filter_rect.width() - 20.0_f32, 32.0_f32),
        ));
        let search_id = Id::new("sidebar_search");
        let focused = ctx.memory(|m| m.has_focus(search_id));
        ui.painter().rect_filled(sr, Rounding::ZERO, C_BLACK);
        stroke_inside(ui.painter(), sr, if focused { C_N500 } else { C_N800 });
        draw_search_icon(
            ui.painter(),
            Pos2::new(sr.left() + 15.0_f32, snap(sr.center().y)),
            C_N500,
        );
        let search_font = sans_font(12.0_f32);
        let show_shortcut_hint = !focused && self.search.is_empty();
        let te_rect = centered_singleline_rect(
            ui,
            sr,
            30.0_f32,
            if show_shortcut_hint { 48.0_f32 } else { 8.0_f32 },
            &search_font,
        );
        ui.allocate_new_ui(UiBuilder::new().max_rect(te_rect), |ui| {
            ui.spacing_mut().interact_size.y = 0.0_f32;
            let mut te_out = TextEdit::singleline(&mut self.search)
                .id(search_id)
                .frame(false)
                .margin(Margin::ZERO)
                .font(search_font.clone())
                .text_color(C_WHITE)
                .hint_text(
                    RichText::new("Filter mods, items, files…")
                        .font(search_font)
                        .color(C_N600),
                )
                .desired_width(f32::INFINITY)
                .show(ui);
            if self.pending_select_all_search {
                self.pending_select_all_search = false;
                te_out.response.request_focus();
                te_out.state.cursor.set_char_range(Some(CCursorRange::two(
                    CCursor::new(0),
                    CCursor::new(self.search.chars().count()),
                )));
                te_out.state.store(ctx, search_id);
            }
        });
        if show_shortcut_hint {
            paint_text_vcentered(
                ui.painter(),
                sr.right() - 10.0_f32,
                snap(sr.center().y),
                Align::Max,
                "Ctrl+F",
                mono_font(10.0_f32),
                C_N600,
            );
        } else if focused && ctx.input(|i| i.key_pressed(Key::Escape)) {
            if !self.search.is_empty() {
                self.search.clear();
            } else {
                ctx.memory_mut(|m| m.surrender_focus(search_id));
            }
        }

        let row_top = snap(sr.bottom() + 8.0_f32);
        let select_rect = Rect::from_min_size(
            Pos2::new(sr.left(), row_top),
            Vec2::new(126.0_f32, 28.0_f32),
        );
        ui.allocate_new_ui(UiBuilder::new().max_rect(select_rect), |ui| {
            sharp_select(
                ui,
                "bucket_select",
                &mut self.open_dropdown,
                &mut self.bucket_filter,
                &[
                    (BucketFilter::All, "All Buckets"),
                    (BucketFilter::Active, "Active"),
                    (BucketFilter::Removed, "Removed"),
                    (BucketFilter::Deps, "Dependencies"),
                    (BucketFilter::Unresolved, "Unresolved"),
                ],
                126.0_f32,
                28.0_f32,
                false,
            );
        });

        let chk_rect = Rect::from_min_max(
            Pos2::new(select_rect.right() + 8.0_f32, row_top),
            Pos2::new(sr.right(), row_top + 28.0_f32),
        );
        ui.allocate_new_ui(UiBuilder::new().max_rect(chk_rect), |ui| {
            ui.with_layout(Layout::right_to_left(Align::Center), |ui| {
                let lbl = if selected_visible_count > 0 {
                    format!("{selected_visible_count} selected")
                } else {
                    "Select all".into()
                };
                let mut chk = all_visible_selected;
                if sharp_checkbox(
                    ui,
                    &mut chk,
                    Some(&lbl),
                    false,
                    true,
                    !visible_indices.is_empty(),
                ) {
                    for &i in visible_indices {
                        let id = self.mods[i].id.clone();
                        if chk {
                            self.selected_ids.insert(id);
                        } else {
                            self.selected_ids.remove(&id);
                        }
                    }
                }
            });
        });

        // Virtualized scrollable mod list (zero ResolvedMod cloning per frame)
        ui.allocate_new_ui(UiBuilder::new().max_rect(list_rect), |ui| {
            apply_scroll_theme(ui, false);
            if visible_indices.is_empty() {
                Frame::none().inner_margin(Margin::same(16.0_f32)).show(ui, |ui| {
                    ui.vertical_centered(|ui| {
                        ui.spacing_mut().item_spacing.y = 10.0_f32;
                        ui.label(
                            RichText::new(if self.metadata.is_some() {
                                "No mods match your search or bucket filter."
                            } else {
                                "Load a save folder or .zip archive to inspect detected mods."
                            })
                            .font(sans_font(12.0_f32))
                            .color(C_N500),
                        );
                        if self.metadata.is_some()
                            && sharp_button(
                                ui,
                                "Clear Filters",
                                32.0_f32,
                                12.0_f32,
                                mono_font(11.0_f32),
                                BtnStyle::OutlineInvert,
                                BtnIcon::None,
                                true,
                                None,
                            )
                            .clicked()
                        {
                            self.search.clear();
                            self.bucket_filter = BucketFilter::All;
                            self.hide_client_only = false;
                        }
                    });
                });
            } else {
                let row_h = 72.0_f32;
                let mut toggle_id: Option<String> = None;
                let mut focus_id: Option<String> = None;
                let mut menu_target: Option<(Pos2, usize)> = None;

                ScrollArea::vertical()
                    .id_salt("sidebar_mods_scroll")
                    .auto_shrink([false, false])
                    .show_rows(ui, row_h, visible_indices.len(), |ui, row_range| {
                        ui.spacing_mut().item_spacing.y = 0.0_f32;
                        let row_w = ui.available_width();
                        for vis_pos in row_range {
                            let idx = visible_indices[vis_pos];
                            let m = &self.mods[idx];
                            let is_active = self.focused_id.as_deref() == Some(m.id.as_str());
                            let is_sel = self.selected_ids.contains(&m.id);
                            let (row_rect, row_resp) =
                                ui.allocate_exact_size(Vec2::new(row_w, row_h), Sense::click());
                            let hovered = row_resp.hovered();
                            if hovered {
                                ui.ctx().set_cursor_icon(CursorIcon::PointingHand);
                            }
                            let bg = if is_active {
                                C_N900
                            } else if hovered {
                                C_N950
                            } else {
                                C_BLACK
                            };
                            let p = ui.painter();
                            let rr = snap_rect(row_rect);
                            p.rect_filled(rr, Rounding::ZERO, bg);
                            let line_y = snap(rr.bottom()) - 0.5_f32;
                            p.line_segment(
                                [Pos2::new(rr.left(), line_y), Pos2::new(rr.right(), line_y)],
                                stroke1(C_N900),
                            );

                            let cb_rect = Rect::from_min_size(
                                Pos2::new(snap(rr.left() + 12.0_f32), snap(rr.top() + 12.0_f32)),
                                Vec2::splat(14.0_f32),
                            );
                            let cb_resp = ui.interact(
                                cb_rect.expand(4.0_f32),
                                Id::new(("cb", m.id.as_str())),
                                Sense::click(),
                            );
                            let (cb_bg, cb_border) = if is_sel {
                                (C_WHITE, C_WHITE)
                            } else if cb_resp.hovered() {
                                (C_BLACK, C_N300)
                            } else {
                                (C_BLACK, C_N600)
                            };
                            p.rect_filled(cb_rect, Rounding::ZERO, cb_bg);
                            if cb_border != cb_bg {
                                stroke_inside(p, cb_rect, cb_border);
                            }
                            if is_sel {
                                draw_check_mark(p, cb_rect, C_BLACK, 2.0_f32);
                            }
                            if cb_resp.clicked() {
                                toggle_id = Some(m.id.clone());
                            } else if row_resp.clicked() {
                                focus_id = Some(m.id.clone());
                            }
                            if row_resp.secondary_clicked() {
                                if let Some(pos) = ctx.input(|i| i.pointer.interact_pos()) {
                                    menu_target = Some((pos, idx));
                                }
                            }

                            let text_x = cb_rect.right() + 10.0_f32;
                            let right_x = rr.right() - 12.0_f32;
                            let name_color = if is_active || hovered { C_WHITE } else { C_N300 };
                            let hits_str = m.total_hits.to_string();
                            let hits_w = p
                                .layout_no_wrap(hits_str.clone(), mono_font(11.0_f32), C_N500)
                                .size()
                                .x;
                            let name_max = (right_x - text_x - hits_w - 10.0_f32).max(32.0_f32);
                            let name_disp =
                                truncate_to_width(p, &m.display_name, &sans_bold(12.5_f32), name_max);
                            paint_text_vcentered(
                                p,
                                text_x,
                                snap(rr.top() + 19.0_f32),
                                Align::Min,
                                name_disp,
                                sans_bold(12.5_f32),
                                name_color,
                            );
                            paint_text_vcentered(
                                p,
                                right_x,
                                snap(rr.top() + 19.0_f32),
                                Align::Max,
                                hits_str,
                                mono_font(11.0_f32),
                                C_N500,
                            );

                            let top_loc = m.evidence.first().map(|e| e.location.as_str()).unwrap_or("—");
                            let ver = m.detected_version.as_deref().unwrap_or("unversioned");
                            let ver_w = p
                                .layout_no_wrap(ver.into(), mono_font(10.5_f32), C_N500)
                                .size()
                                .x;
                            let loc_max = (right_x - text_x - ver_w - 10.0_f32).max(40.0_f32);
                            let loc_disp =
                                truncate_to_width(p, top_loc, &mono_font(10.5_f32), loc_max);
                            paint_text_vcentered(
                                p,
                                text_x,
                                snap(rr.top() + 38.0_f32),
                                Align::Min,
                                loc_disp,
                                mono_font(10.5_f32),
                                C_N500,
                            );
                            paint_text_vcentered(
                                p,
                                right_x,
                                snap(rr.top() + 38.0_f32),
                                Align::Max,
                                ver,
                                mono_font(10.5_f32),
                                C_N500,
                            );

                            let mut tx = text_x;
                            let tag_cy = snap(rr.top() + 56.0_f32);
                            let b_lbl = m.bucket.short_label();
                            paint_text_vcentered(
                                p,
                                tx,
                                tag_cy,
                                Align::Min,
                                b_lbl,
                                mono_font(10.0_f32),
                                C_N400,
                            );
                            tx += p
                                .layout_no_wrap(b_lbl.into(), mono_font(10.0_f32), C_N400)
                                .size()
                                .x
                                + 8.0_f32;
                            if m.is_client_only {
                                paint_text_vcentered(
                                    p,
                                    tx,
                                    tag_cy,
                                    Align::Min,
                                    "CLIENT",
                                    mono_font(10.0_f32),
                                    C_N500,
                                );
                                tx += p
                                    .layout_no_wrap("CLIENT".into(), mono_font(10.0_f32), C_N500)
                                    .size()
                                    .x
                                    + 8.0_f32;
                            }
                            if m.modrinth.is_some() {
                                paint_text_vcentered(
                                    p,
                                    tx,
                                    tag_cy,
                                    Align::Min,
                                    "MR",
                                    mono_font(10.0_f32),
                                    C_N300,
                                );
                                tx += p
                                    .layout_no_wrap("MR".into(), mono_font(10.0_f32), C_N300)
                                    .size()
                                    .x
                                    + 8.0_f32;
                            }
                            if m.curseforge.is_some() {
                                paint_text_vcentered(
                                    p,
                                    tx,
                                    tag_cy,
                                    Align::Min,
                                    "CF",
                                    mono_font(10.0_f32),
                                    C_N300,
                                );
                            }
                        }
                    });

                if let Some(id) = toggle_id {
                    if !self.selected_ids.remove(&id) {
                        self.selected_ids.insert(id);
                    }
                }
                if let Some(id) = focus_id {
                    self.focused_id = Some(id.clone());
                    if !self.only_focused {
                        self.scroll_to_mod = Some(id);
                    }
                }
                if let Some((pos, idx)) = menu_target {
                    let mod_ref = self.mods[idx].clone();
                    self.open_mod_context_menu(pos, &mod_ref);
                }
            }
        });

        // Bottom batch export bar (h=44, p=8)
        if !visible_indices.is_empty() {
            let batch_rect = Rect::from_min_size(
                Pos2::new(rect.left(), list_rect.bottom()),
                Vec2::new(rect.width(), batch_h),
            );
            ui.painter().rect_filled(batch_rect, Rounding::ZERO, C_BLACK);
            ui.painter().line_segment(
                [
                    Pos2::new(batch_rect.left(), batch_rect.top()),
                    Pos2::new(batch_rect.right(), batch_rect.top()),
                ],
                stroke1(C_N800),
            );
            ui.allocate_new_ui(UiBuilder::new().max_rect(batch_rect.shrink(8.0_f32)), |ui| {
                ui.horizontal(|ui| {
                    ui.spacing_mut().item_spacing.x = 6.0_f32;
                    sharp_select(
                        ui,
                        "batch_fmt_select",
                        &mut self.open_dropdown,
                        &mut self.batch_format,
                        &[
                            (BatchFormat::Markdown, "Markdown"),
                            (BatchFormat::Json, "JSON"),
                            (BatchFormat::Csv, "CSV"),
                        ],
                        122.0_f32,
                        28.0_f32,
                        true,
                    );
                    if sharp_button(
                        ui,
                        &format!("Export {export_count}"),
                        28.0_f32,
                        8.0_f32,
                        mono_font(11.0_f32),
                        BtnStyle::OutlineInvert,
                        BtnIcon::Download,
                        true,
                        Some(ui.available_width()),
                    )
                    .clicked()
                    {
                        self.export_report(self.batch_format, true, now);
                    }
                });
            });
        }
    }

    fn render_main_panel(
        &mut self,
        ui: &mut Ui,
        rect: Rect,
        visible_indices: &[usize],
        ctx: &Context,
        now: f64,
    ) {
        let toolbar_h = 44.0_f32;
        let toolbar_rect = Rect::from_min_size(rect.min, Vec2::new(rect.width(), toolbar_h));
        let content_rect = Rect::from_min_max(
            Pos2::new(rect.left(), toolbar_rect.bottom()),
            rect.max,
        );

        // Toolbar (Light View | Dark View + Report name) — explicit manual Rect layout
        ui.painter().rect_filled(toolbar_rect, Rounding::ZERO, C_BLACK);
        let tb_line_y = snap(toolbar_rect.bottom()) - 0.5_f32;
        ui.painter().line_segment(
            [Pos2::new(toolbar_rect.left(), tb_line_y), Pos2::new(toolbar_rect.right(), tb_line_y)],
            stroke1(C_N800),
        );

        let tb_cy = snap(toolbar_rect.center().y);
        let tab_top = snap(tb_cy - 14.0_f32);
        let light_active = self.tone == PreviewTone::Light;
        let lw = (ui
            .painter()
            .layout_no_wrap("Light View".into(), sans_font(11.0_f32), C_WHITE)
            .size()
            .x
            + 20.0_f32)
            .ceil();
        let dw = (ui
            .painter()
            .layout_no_wrap("Dark View".into(), sans_font(11.0_f32), C_WHITE)
            .size()
            .x
            + 20.0_f32)
            .ceil();
        let lr = snap_rect(Rect::from_min_size(
            Pos2::new(toolbar_rect.left() + 20.0_f32, tab_top),
            Vec2::new(lw, 28.0_f32),
        ));
        let dr = snap_rect(Rect::from_min_size(
            Pos2::new(lr.right(), tab_top),
            Vec2::new(dw, 28.0_f32),
        ));
        let full_tabs = Rect::from_min_max(lr.min, dr.max);

        let lresp = ui.interact(lr, Id::new("tone_light_btn"), Sense::click());
        let dresp = ui.interact(dr, Id::new("tone_dark_btn"), Sense::click());
        if lresp.hovered() || dresp.hovered() {
            ui.ctx().set_cursor_icon(CursorIcon::PointingHand);
        }

        // Paint inactive border FIRST, then pure white active tab ON TOP (zero dark hairline!)
        ui.painter().rect_filled(full_tabs, Rounding::ZERO, C_BLACK);
        stroke_inside(ui.painter(), full_tabs, C_N800);
        if light_active {
            ui.painter().rect_filled(lr, Rounding::ZERO, C_WHITE);
        } else {
            ui.painter().rect_filled(dr, Rounding::ZERO, C_WHITE);
        }

        paint_text_vcentered(
            ui.painter(),
            lr.center().x,
            tb_cy,
            Align::Center,
            "Light View",
            sans_font(11.0_f32),
            if light_active {
                C_BLACK
            } else if lresp.hovered() {
                C_WHITE
            } else {
                C_N400
            },
        );
        paint_text_vcentered(
            ui.painter(),
            dr.center().x,
            tb_cy,
            Align::Center,
            "Dark View",
            sans_font(11.0_f32),
            if !light_active {
                C_BLACK
            } else if dresp.hovered() {
                C_WHITE
            } else {
                C_N400
            },
        );
        if lresp.clicked() {
            self.set_tone(PreviewTone::Light);
        }
        if dresp.clicked() {
            self.set_tone(PreviewTone::Dark);
        }

        let Some(meta) = self.metadata.clone() else {
            // Empty state matching WorkspaceView.tsx
            ui.painter().rect_filled(content_rect, Rounding::ZERO, C_BLACK);
            paint_quota_pattern(ui, content_rect, 0.6_f32);

            let heading = if self.error_message.is_some() {
                "Unable to Read Save"
            } else {
                "Drop a Minecraft Save"
            };
            let h_galley = ui
                .painter()
                .layout_no_wrap(heading.into(), editorial_font(36.0_f32), C_WHITE);

            let mut job = LayoutJob::default();
            job.wrap.max_width = 468.0_f32;
            job.halign = Align::Center;
            if let Some(ref err) = self.error_message {
                job.append(
                    err.as_str(),
                    0.0_f32,
                    TextFormat::simple(sans_font(13.5_f32), C_N400),
                );
            } else {
                let normal = TextFormat::simple(sans_font(13.5_f32), C_N400);
                let code = TextFormat::simple(mono_font(12.5_f32), C_N200);
                job.append("Drop a Java 1.13+ world folder or ", 0.0_f32, normal.clone());
                job.append(".zip", 0.0_f32, code.clone());
                job.append(" archive to parse ", 0.0_f32, normal.clone());
                job.append("level.dat", 0.0_f32, code.clone());
                job.append(", ", 0.0_f32, normal.clone());
                job.append("data/*.dat", 0.0_f32, code.clone());
                job.append(", and Anvil ", 0.0_f32, normal.clone());
                job.append(".mca", 0.0_f32, code);
                job.append(" chunks locally.", 0.0_f32, normal);
            }
            let d_galley = ui.painter().layout_job(job);

            let saves_preview_count = self.detected_saves.len().min(6);
            let recent_count = self.recent_worlds.len().min(5);
            let row_h = 46.0_f32;
            let saves_block_h = if saves_preview_count > 0 {
                20.0_f32 + 22.0_f32 + (saves_preview_count as f32) * row_h
            } else if self.is_discovering_saves {
                30.0_f32
            } else {
                0.0_f32
            };
            let recent_block_h = if recent_count > 0 {
                20.0_f32 + 22.0_f32 + (recent_count as f32) * row_h
            } else {
                0.0_f32
            };

            let gap1 = 16.0_f32;
            let gap2 = 20.0_f32;
            let btn_h = 36.0_f32;
            let total_h = h_galley.size().y
                + gap1
                + d_galley.size().y
                + gap2
                + btn_h
                + saves_block_h
                + recent_block_h;
            let top_pad = ((content_rect.height() - total_h) * 0.5_f32).max(24.0_f32);
            let canvas_h = (top_pad + total_h + 24.0_f32).max(content_rect.height());

            ui.allocate_new_ui(UiBuilder::new().max_rect(content_rect), |ui| {
                apply_scroll_theme(ui, false);
                ScrollArea::vertical()
                    .id_salt("empty_state_scroll")
                    .auto_shrink([false, false])
                    .show(ui, |ui| {
                        let (canvas_r, _) = ui.allocate_exact_size(
                            Vec2::new(content_rect.width(), canvas_h),
                            Sense::hover(),
                        );
                        let top_y = snap(canvas_r.top() + top_pad);
                        let cx = canvas_r.center().x;

                        ui.painter().galley(
                            Pos2::new(snap(cx - h_galley.rect.center().x), top_y),
                            h_galley.clone(),
                            C_WHITE,
                        );
                        let desc_y = top_y + h_galley.size().y + gap1;
                        ui.painter().galley(
                            Pos2::new(snap(cx - d_galley.rect.center().x), desc_y),
                            d_galley.clone(),
                            C_N400,
                        );

                        let b1_w = (ui
                            .painter()
                            .layout_no_wrap("Browse Folder".into(), sans_font(12.0_f32), C_BLACK)
                            .size()
                            .x
                            + 28.0_f32)
                            .ceil();
                        let b2_w = (ui
                            .painter()
                            .layout_no_wrap("Locate Saves".into(), sans_font(12.0_f32), C_WHITE)
                            .size()
                            .x
                            + 28.0_f32)
                            .ceil();
                        let b3_w = (ui
                            .painter()
                            .layout_no_wrap("Import .zip".into(), sans_font(12.0_f32), C_WHITE)
                            .size()
                            .x
                            + 28.0_f32)
                            .ceil();
                        let btn_gap = 10.0_f32;
                        let btns_w = b1_w + btn_gap + b2_w + btn_gap + b3_w;
                        let btns_y = desc_y + d_galley.size().y + gap2;
                        let btn_rect = Rect::from_min_size(
                            Pos2::new(snap(cx - btns_w * 0.5_f32), btns_y),
                            Vec2::new(btns_w, btn_h),
                        );
                        ui.allocate_new_ui(UiBuilder::new().max_rect(btn_rect), |ui| {
                            ui.horizontal(|ui| {
                                ui.spacing_mut().item_spacing.x = btn_gap;
                                if sharp_button(
                                    ui,
                                    "Browse Folder",
                                    btn_h,
                                    14.0_f32,
                                    sans_font(12.0_f32),
                                    BtnStyle::PrimaryWhite,
                                    BtnIcon::None,
                                    true,
                                    Some(b1_w),
                                )
                                .clicked()
                                {
                                    self.pick_folder_and_scan(ctx);
                                }
                                if sharp_button(
                                    ui,
                                    "Locate Saves",
                                    btn_h,
                                    14.0_f32,
                                    sans_font(12.0_f32),
                                    BtnStyle::OutlineInvert,
                                    BtnIcon::None,
                                    true,
                                    Some(b2_w),
                                )
                                .clicked()
                                {
                                    self.add_launcher_folder(ctx, now);
                                }
                                if sharp_button(
                                    ui,
                                    "Import .zip",
                                    btn_h,
                                    14.0_f32,
                                    sans_font(12.0_f32),
                                    BtnStyle::OutlineInvert,
                                    BtnIcon::None,
                                    true,
                                    Some(b3_w),
                                )
                                .clicked()
                                {
                                    self.pick_zip_and_scan(ctx);
                                }
                            });
                        });

                        let mut cursor_y = btns_y + btn_h;
                        let rw = (canvas_r.width() - 48.0_f32).clamp(260.0_f32, 460.0_f32);
                        let rx_left = snap(cx - rw * 0.5_f32);

                        if saves_preview_count > 0 {
                            let hdr_y = snap(cursor_y + 20.0_f32);
                            let hdr_cy = snap(hdr_y + 9.0_f32);
                            let hdr_lbl = format!("DETECTED SAVES ({})", self.detected_saves.len());
                            paint_text_vcentered(
                                ui.painter(),
                                rx_left,
                                hdr_cy,
                                Align::Min,
                                hdr_lbl.as_str(),
                                mono_font(10.0_f32),
                                C_N500,
                            );

                            let add_g = ui.painter().layout_no_wrap(
                                "+ Folder".into(),
                                mono_font(10.0_f32),
                                C_N500,
                            );
                            let res_g = ui.painter().layout_no_wrap(
                                "Rescan".into(),
                                mono_font(10.0_f32),
                                C_N500,
                            );
                            let res_rect = Rect::from_min_size(
                                Pos2::new(rx_left + rw - res_g.size().x - 6.0_f32, hdr_y),
                                Vec2::new(res_g.size().x + 6.0_f32, 18.0_f32),
                            );
                            let add_rect = Rect::from_min_size(
                                Pos2::new(res_rect.left() - add_g.size().x - 14.0_f32, hdr_y),
                                Vec2::new(add_g.size().x + 8.0_f32, 18.0_f32),
                            );
                            let res_resp = ui.interact(
                                res_rect,
                                Id::new("empty_saves_rescan"),
                                Sense::click(),
                            );
                            let add_resp = ui.interact(
                                add_rect,
                                Id::new("empty_saves_add_folder"),
                                Sense::click(),
                            );
                            if res_resp.hovered() || add_resp.hovered() {
                                ui.ctx().set_cursor_icon(CursorIcon::PointingHand);
                            }
                            paint_text_vcentered(
                                ui.painter(),
                                add_rect.right() - 2.0_f32,
                                hdr_cy,
                                Align::Max,
                                "+ Folder",
                                mono_font(10.0_f32),
                                if add_resp.hovered() { C_WHITE } else { C_N500 },
                            );
                            paint_text_vcentered(
                                ui.painter(),
                                rx_left + rw,
                                hdr_cy,
                                Align::Max,
                                "Rescan",
                                mono_font(10.0_f32),
                                if res_resp.hovered() { C_WHITE } else { C_N500 },
                            );
                            if add_resp.clicked() {
                                self.add_launcher_folder(ctx, now);
                            }
                            if res_resp.clicked() {
                                self.trigger_saves_discovery(ctx);
                            }

                            let list_top = snap(hdr_y + 22.0_f32);
                            let list_rect = snap_rect(Rect::from_min_size(
                                Pos2::new(rx_left, list_top),
                                Vec2::new(rw, (saves_preview_count as f32) * row_h),
                            ));
                            ui.painter().rect_filled(list_rect, Rounding::ZERO, C_BLACK);

                            let mut chosen_save: Option<PathBuf> = None;
                            for (idx, item) in
                                self.detected_saves.iter().take(saves_preview_count).enumerate()
                            {
                                let row_r = snap_rect(Rect::from_min_size(
                                    Pos2::new(
                                        list_rect.left(),
                                        list_rect.top() + (idx as f32) * row_h,
                                    ),
                                    Vec2::new(rw, row_h),
                                ));
                                let row_resp = ui.interact(
                                    row_r,
                                    Id::new(("empty_detected_row", idx)),
                                    Sense::click(),
                                );
                                if row_resp.hovered() {
                                    ui.ctx().set_cursor_icon(CursorIcon::PointingHand);
                                    ui.painter().rect_filled(row_r, Rounding::ZERO, C_N950);
                                }
                                if idx > 0 {
                                    let dy = snap(row_r.top()) + 0.5_f32;
                                    ui.painter().line_segment(
                                        [Pos2::new(row_r.left(), dy), Pos2::new(row_r.right(), dy)],
                                        stroke1(C_N900),
                                    );
                                }
                                let text_max = (rw - 24.0_f32).max(80.0_f32);
                                let title_fit = truncate_to_width(
                                    ui.painter(),
                                    item.level_name.as_str(),
                                    &sans_font(12.0_f32),
                                    text_max * 0.62_f32,
                                );
                                let (sans_base, sans_cap_mid) = {
                                    let ref_s = ui.painter().layout_no_wrap(
                                        "H".into(),
                                        sans_font(12.0_f32),
                                        C_WHITE,
                                    );
                                    if ref_s.mesh_bounds.height() > 0.0_f32 {
                                        (ref_s.mesh_bounds.bottom(), ref_s.mesh_bounds.center().y)
                                    } else {
                                        (ref_s.size().y, ref_s.size().y * 0.5_f32)
                                    }
                                };
                                let folder_base =
                                    font_baseline_offset(ui.painter(), mono_font(10.5_f32));
                                let title_col = if row_resp.hovered() { C_WHITE } else { C_N200 };
                                let sans_g = ui.painter().layout_no_wrap(
                                    title_fit,
                                    sans_font(12.0_f32),
                                    title_col,
                                );
                                let title_w = sans_g.size().x;
                                let row1_top = snap(row_r.top() + 15.0_f32 - sans_cap_mid);
                                let row1_baseline = row1_top + sans_base;
                                ui.painter().galley(
                                    Pos2::new(snap(row_r.left() + 12.0_f32), row1_top),
                                    sans_g,
                                    title_col,
                                );
                                if !item.folder_name.is_empty() {
                                    let rem_w = (text_max - title_w - 8.0_f32).max(24.0_f32);
                                    let folder_fit = truncate_to_width(
                                        ui.painter(),
                                        item.folder_name.as_str(),
                                        &mono_font(10.5_f32),
                                        rem_w,
                                    );
                                    let folder_g = ui.painter().layout_no_wrap(
                                        folder_fit,
                                        mono_font(10.5_f32),
                                        C_N500,
                                    );
                                    ui.painter().galley(
                                        Pos2::new(
                                            snap(row_r.left() + 12.0_f32 + title_w + 8.0_f32),
                                            snap(row1_baseline - folder_base),
                                        ),
                                        folder_g,
                                        C_N500,
                                    );
                                }
                                let sub = format!("{} · {}", item.mc_version, item.launcher);
                                let sub_fit = truncate_to_width(
                                    ui.painter(),
                                    sub.as_str(),
                                    &mono_font(10.5_f32),
                                    text_max,
                                );
                                paint_text_vcentered(
                                    ui.painter(),
                                    row_r.left() + 12.0_f32,
                                    snap(row_r.top() + 33.0_f32),
                                    Align::Min,
                                    sub_fit.as_str(),
                                    mono_font(10.5_f32),
                                    C_N500,
                                );
                                if row_resp.clicked() {
                                    chosen_save = Some(item.path.clone());
                                }
                            }
                            stroke_inside(ui.painter(), list_rect, C_N800);
                            if let Some(p) = chosen_save {
                                self.start_scan_path(p, ctx.clone());
                            }
                            cursor_y = list_rect.bottom();
                        } else if self.is_discovering_saves {
                            paint_text_vcentered(
                                ui.painter(),
                                cx,
                                snap(cursor_y + 20.0_f32),
                                Align::Center,
                                "Scanning installed launchers for saves…",
                                mono_font(10.5_f32),
                                C_N500,
                            );
                            cursor_y += 30.0_f32;
                        }

                        if recent_count > 0 {
                            let hdr_y = snap(cursor_y + 20.0_f32);
                            let hdr_cy = snap(hdr_y + 9.0_f32);
                            paint_text_vcentered(
                                ui.painter(),
                                rx_left,
                                hdr_cy,
                                Align::Min,
                                "RECENT WORLDS",
                                mono_font(10.0_f32),
                                C_N500,
                            );
                            let clr_g = ui.painter().layout_no_wrap(
                                "Clear".into(),
                                mono_font(10.0_f32),
                                C_N500,
                            );
                            let clr_rect = Rect::from_min_size(
                                Pos2::new(rx_left + rw - clr_g.size().x - 6.0_f32, hdr_y),
                                Vec2::new(clr_g.size().x + 6.0_f32, 18.0_f32),
                            );
                            let clr_resp =
                                ui.interact(clr_rect, Id::new("empty_recent_clear"), Sense::click());
                            if clr_resp.hovered() {
                                ui.ctx().set_cursor_icon(CursorIcon::PointingHand);
                            }
                            paint_text_vcentered(
                                ui.painter(),
                                rx_left + rw,
                                hdr_cy,
                                Align::Max,
                                "Clear",
                                mono_font(10.0_f32),
                                if clr_resp.hovered() { C_WHITE } else { C_N500 },
                            );
                            if clr_resp.clicked() {
                                self.clear_recent_worlds();
                            }

                            let list_top = snap(hdr_y + 22.0_f32);
                            let list_rect = snap_rect(Rect::from_min_size(
                                Pos2::new(rx_left, list_top),
                                Vec2::new(rw, (recent_count as f32) * row_h),
                            ));
                            ui.painter().rect_filled(list_rect, Rounding::ZERO, C_BLACK);

                            let mut open_idx: Option<usize> = None;
                            let mut remove_idx: Option<usize> = None;
                            let snapshot = self.recent_worlds.clone();
                            for (idx, item) in snapshot.iter().take(recent_count).enumerate() {
                                let row_r = snap_rect(Rect::from_min_size(
                                    Pos2::new(
                                        list_rect.left(),
                                        list_rect.top() + (idx as f32) * row_h,
                                    ),
                                    Vec2::new(rw, row_h),
                                ));
                                let del_r = Rect::from_min_size(
                                    Pos2::new(row_r.right() - 30.0_f32, row_r.top() + 8.0_f32),
                                    Vec2::new(24.0_f32, 30.0_f32),
                                );
                                let main_r = Rect::from_min_max(
                                    row_r.min,
                                    Pos2::new(del_r.left(), row_r.bottom()),
                                );
                                let row_resp = ui.interact(
                                    main_r,
                                    Id::new(("empty_recent_row", idx)),
                                    Sense::click(),
                                );
                                let del_resp = ui.interact(
                                    del_r,
                                    Id::new(("empty_recent_del", idx)),
                                    Sense::click(),
                                );
                                let row_hov = row_resp.hovered() || del_resp.hovered();
                                if row_hov {
                                    ui.ctx().set_cursor_icon(CursorIcon::PointingHand);
                                    ui.painter().rect_filled(row_r, Rounding::ZERO, C_N950);
                                }
                                if idx > 0 {
                                    let dy = snap(row_r.top()) + 0.5_f32;
                                    ui.painter().line_segment(
                                        [Pos2::new(row_r.left(), dy), Pos2::new(row_r.right(), dy)],
                                        stroke1(C_N900),
                                    );
                                }

                                let text_max = (rw - 46.0_f32).max(80.0_f32);
                                let title_fit = truncate_to_width(
                                    ui.painter(),
                                    item.level_name.as_str(),
                                    &sans_font(12.0_f32),
                                    text_max * 0.65_f32,
                                );
                                let (sans_base, sans_cap_mid) = {
                                    let ref_s = ui.painter().layout_no_wrap(
                                        "H".into(),
                                        sans_font(12.0_f32),
                                        C_WHITE,
                                    );
                                    if ref_s.mesh_bounds.height() > 0.0_f32 {
                                        (ref_s.mesh_bounds.bottom(), ref_s.mesh_bounds.center().y)
                                    } else {
                                        (ref_s.size().y, ref_s.size().y * 0.5_f32)
                                    }
                                };
                                let folder_base =
                                    font_baseline_offset(ui.painter(), mono_font(10.5_f32));
                                let title_col = if row_hov { C_WHITE } else { C_N200 };
                                let sans_g = ui.painter().layout_no_wrap(
                                    title_fit.clone(),
                                    sans_font(12.0_f32),
                                    title_col,
                                );
                                let title_w = sans_g.size().x;
                                let row1_top = snap(row_r.top() + 15.0_f32 - sans_cap_mid);
                                let row1_baseline = row1_top + sans_base;
                                ui.painter().galley(
                                    Pos2::new(snap(row_r.left() + 12.0_f32), row1_top),
                                    sans_g,
                                    title_col,
                                );
                                if !item.folder_name.is_empty() {
                                    let rem_w = (text_max - title_w - 8.0_f32).max(24.0_f32);
                                    let folder_fit = truncate_to_width(
                                        ui.painter(),
                                        item.folder_name.as_str(),
                                        &mono_font(10.5_f32),
                                        rem_w,
                                    );
                                    let folder_g = ui.painter().layout_no_wrap(
                                        folder_fit,
                                        mono_font(10.5_f32),
                                        C_N500,
                                    );
                                    ui.painter().galley(
                                        Pos2::new(
                                            snap(row_r.left() + 12.0_f32 + title_w + 8.0_f32),
                                            snap(row1_baseline - folder_base),
                                        ),
                                        folder_g,
                                        C_N500,
                                    );
                                }
                                let sub = format!(
                                    "{} · {} · {} mods",
                                    item.mc_version, item.loader, item.mod_count
                                );
                                let sub_fit = truncate_to_width(
                                    ui.painter(),
                                    sub.as_str(),
                                    &mono_font(10.5_f32),
                                    text_max,
                                );
                                paint_text_vcentered(
                                    ui.painter(),
                                    row_r.left() + 12.0_f32,
                                    snap(row_r.top() + 33.0_f32),
                                    Align::Min,
                                    sub_fit.as_str(),
                                    mono_font(10.5_f32),
                                    C_N500,
                                );
                                draw_close_x(
                                    ui.painter(),
                                    del_r.center(),
                                    9.0_f32,
                                    if del_resp.hovered() { C_WHITE } else { C_N600 },
                                );

                                if row_resp.clicked() {
                                    open_idx = Some(idx);
                                } else if del_resp.clicked() {
                                    remove_idx = Some(idx);
                                }
                            }
                            stroke_inside(ui.painter(), list_rect, C_N800);

                            if let Some(idx) = open_idx {
                                self.open_recent_world(idx, ctx, now);
                            } else if let Some(idx) = remove_idx {
                                self.remove_recent_world(idx);
                            }
                        }
                    });
            });
            return;
        };

        // Report View — identical full-width dimensions for Light View and Dark View!
        let is_light = self.tone == PreviewTone::Light;
        let bg = if is_light { C_WHITE } else { C_BLACK };
        let heading_col = if is_light { C_N950 } else { C_WHITE };
        let strong_col = if is_light { Color32::from_rgb(38, 38, 38) } else { C_N300 };
        let body_col = if is_light { Color32::from_rgb(23, 23, 23) } else { C_N200 };
        let muted_col = if is_light { C_N600 } else { C_N500 };
        let divider_col = if is_light { C_N300 } else { C_N800 };
        let link_col = if is_light { C_BLUE_TEXT } else { C_WHITE };
        let link_hover = if is_light { C_BLUE_HOVER } else { C_N300 };
        let helper_link = if is_light { Color32::from_rgb(38, 38, 38) } else { C_N300 };

        let report_indices: Vec<usize> = if self.only_focused {
            if let Some(ref fid) = self.focused_id {
                let matched: Vec<usize> = visible_indices
                    .iter()
                    .copied()
                    .filter(|&i| self.mods[i].id == *fid)
                    .collect();
                if matched.is_empty() {
                    visible_indices.to_vec()
                } else {
                    matched
                }
            } else {
                visible_indices.to_vec()
            }
        } else {
            visible_indices.to_vec()
        };

        let bucket_order = [
            ModBucket::Active,
            ModBucket::RequiredDependency,
            ModBucket::HistoricalRemoved,
            ModBucket::Unresolved,
        ];
        let present_buckets: Vec<ModBucket> = bucket_order
            .iter()
            .copied()
            .filter(|b| report_indices.iter().any(|&i| self.mods[i].bucket == *b))
            .collect();

        ui.painter().rect_filled(content_rect, Rounding::ZERO, bg);
        ui.allocate_new_ui(UiBuilder::new().max_rect(content_rect), |ui| {
            apply_scroll_theme(ui, is_light);
            ScrollArea::vertical()
                .id_salt("report_full_scroll")
                .auto_shrink([false, false])
                .show_viewport(ui, |ui, viewport| {
                    let origin_x = ui.cursor().left();
                    let origin_y = ui.cursor().top();
                    // Identical full-width padding (px=32, py=24) for Light View and Dark View
                    Frame::none()
                        .fill(bg)
                        .inner_margin(Margin::symmetric(32.0_f32, 24.0_f32))
                        .show(ui, |ui| {
                            let full_w = ui.available_width();
                            ui.set_width(full_w);
                            ui.spacing_mut().item_spacing.y = 0.0_f32;

                            let cache_key = (full_w.round() as u32, is_light, self.only_focused);
                            if self.card_cache_key != cache_key {
                                self.card_heights.clear();
                                self.card_cache_key = cache_key;
                            }

                            // Top mini metadata bar (matches WorkspaceView.tsx)
                            let (bar_r, _) = ui.allocate_exact_size(
                                Vec2::new(full_w, 18.0_f32),
                                Sense::hover(),
                            );
                            let bar_cy = snap(bar_r.center().y);
                            let mut bx = snap(bar_r.left());
                            let bar_font = mono_font(11.0_f32);
                            let mode_txt = if is_light { "Light view" } else { "Dark view" };
                            paint_text_vcentered(
                                ui.painter(),
                                bx,
                                bar_cy,
                                Align::Min,
                                mode_txt,
                                bar_font.clone(),
                                muted_col,
                            );
                            bx += ui
                                .painter()
                                .layout_no_wrap(mode_txt.into(), bar_font.clone(), muted_col)
                                .size()
                                .x
                                + 6.0_f32;
                            for (idx, b) in present_buckets.iter().copied().enumerate() {
                                let sep = if idx == 0 { "·" } else { "/" };
                                paint_text_vcentered(
                                    ui.painter(),
                                    bx,
                                    bar_cy,
                                    Align::Min,
                                    sep,
                                    bar_font.clone(),
                                    if is_light { C_N400 } else { C_N700 },
                                );
                                bx += ui
                                    .painter()
                                    .layout_no_wrap(sep.into(), bar_font.clone(), muted_col)
                                    .size()
                                    .x
                                    + 6.0_f32;
                                let jl = bucket_jump_label(b);
                                let gw = ui
                                    .painter()
                                    .layout_no_wrap(jl.into(), bar_font.clone(), helper_link)
                                    .size()
                                    .x;
                                let jr = Rect::from_min_size(
                                    Pos2::new(bx, bar_r.top()),
                                    Vec2::new(gw, bar_r.height()),
                                );
                                let jresp = ui.interact(jr, Id::new(("jump_b", b)), Sense::click());
                                if jresp.hovered() {
                                    ui.ctx().set_cursor_icon(CursorIcon::PointingHand);
                                }
                                let jc = if jresp.hovered() { heading_col } else { helper_link };
                                paint_text_vcentered(
                                    ui.painter(),
                                    jr.left(),
                                    bar_cy,
                                    Align::Min,
                                    jl,
                                    bar_font.clone(),
                                    jc,
                                );
                                let uy = snap(bar_cy + 7.0_f32) + 0.5_f32;
                                ui.painter().line_segment(
                                    [Pos2::new(jr.left(), uy), Pos2::new(jr.right(), uy)],
                                    stroke1(jc),
                                );
                                if jresp.clicked() {
                                    self.only_focused = false;
                                    self.scroll_to_bucket = Some(b);
                                }
                                bx = jr.right() + 6.0_f32;
                            }

                            let status_txt = if self.is_scanning {
                                self.last_progress.message.as_str()
                            } else {
                                "Everything runs locally"
                            };
                            let status_w = ui
                                .painter()
                                .layout_no_wrap(status_txt.into(), bar_font.clone(), muted_col)
                                .size()
                                .x;
                            let status_x = snap(bar_r.right());
                            paint_text_vcentered(
                                ui.painter(),
                                status_x,
                                bar_cy,
                                Align::Max,
                                status_txt,
                                bar_font.clone(),
                                muted_col,
                            );
                            if self.focused_id.is_some() {
                                let fl = if self.only_focused {
                                    "Show full report"
                                } else {
                                    "Focus selected"
                                };
                                let fw = ui
                                    .painter()
                                    .layout_no_wrap(fl.into(), bar_font.clone(), helper_link)
                                    .size()
                                    .x;
                                let fr = Rect::from_min_size(
                                    Pos2::new(status_x - status_w - 14.0_f32 - fw, bar_r.top()),
                                    Vec2::new(fw, bar_r.height()),
                                );
                                if fr.left() > bx + 12.0_f32 {
                                    let fresp = ui.interact(
                                        fr,
                                        Id::new("focus_toggle_link"),
                                        Sense::click(),
                                    );
                                    if fresp.hovered() {
                                        ui.ctx().set_cursor_icon(CursorIcon::PointingHand);
                                    }
                                    let fc =
                                        if fresp.hovered() { heading_col } else { helper_link };
                                    paint_text_vcentered(
                                        ui.painter(),
                                        fr.left(),
                                        bar_cy,
                                        Align::Min,
                                        fl,
                                        bar_font,
                                        fc,
                                    );
                                    let uy = snap(bar_cy + 7.0_f32) + 0.5_f32;
                                    ui.painter().line_segment(
                                        [Pos2::new(fr.left(), uy), Pos2::new(fr.right(), uy)],
                                        stroke1(fc),
                                    );
                                    if fresp.clicked() {
                                        self.only_focused = !self.only_focused;
                                    }
                                }
                            }

                            ui.add_space(16.0_f32);

                            // Thin 1px progress bar while scanning
                            if self.is_scanning && self.last_progress.files_total > 0 {
                                let ratio = (self.last_progress.files_done as f32
                                    / self.last_progress.files_total as f32)
                                    .clamp(0.05_f32, 1.0_f32);
                                let (pr, _) = ui.allocate_exact_size(
                                    Vec2::new(full_w, 1.0_f32),
                                    Sense::hover(),
                                );
                                ui.painter().rect_filled(
                                    pr,
                                    Rounding::ZERO,
                                    if is_light { C_N200 } else { C_N800 },
                                );
                                ui.painter().rect_filled(
                                    Rect::from_min_size(
                                        pr.min,
                                        Vec2::new(pr.width() * ratio, 1.0_f32),
                                    ),
                                    Rounding::ZERO,
                                    if is_light { C_BLACK } else { C_WHITE },
                                );
                                ui.add_space(12.0_f32);
                            }

                            // Report Header matching ReportDocument.tsx (level_name + inline folder_name on baseline)
                            {
                                let title_font =
                                    sans_bold(if is_light { 24.0_f32 } else { 22.0_f32 });
                                let folder_font = mono_font(12.0_f32);
                                let title_g = ui.painter().layout(
                                    meta.level_name.clone(),
                                    title_font.clone(),
                                    heading_col,
                                    full_w,
                                );
                                if meta.folder_name.trim().is_empty() {
                                    let (tr, _) = ui.allocate_exact_size(
                                        Vec2::new(full_w, title_g.size().y),
                                        Sense::hover(),
                                    );
                                    ui.painter().galley(
                                        Pos2::new(snap(tr.left()), snap(tr.top())),
                                        title_g,
                                        heading_col,
                                    );
                                } else {
                                    let folder_g = ui.painter().layout_no_wrap(
                                        meta.folder_name.clone(),
                                        folder_font.clone(),
                                        muted_col,
                                    );
                                    let (t_base, f_base) = {
                                        let p = ui.painter();
                                        let rt = p.layout_no_wrap(
                                            "H".into(),
                                            title_font,
                                            heading_col,
                                        );
                                        let rf = p.layout_no_wrap(
                                            "H".into(),
                                            folder_font,
                                            muted_col,
                                        );
                                        let tb = if rt.mesh_bounds.height() > 0.0_f32 {
                                            rt.mesh_bounds.bottom()
                                        } else {
                                            rt.size().y
                                        };
                                        let fb = if rf.mesh_bounds.height() > 0.0_f32 {
                                            rf.mesh_bounds.bottom()
                                        } else {
                                            rf.size().y
                                        };
                                        (tb, fb)
                                    };
                                    let gap_x = 10.0_f32;
                                    let last_line_w = title_g
                                        .rows
                                        .last()
                                        .map(|r| r.rect.size().x)
                                        .unwrap_or(0.0_f32);
                                    let inline_fits =
                                        last_line_w + gap_x + folder_g.size().x <= full_w;
                                    let total_h = if inline_fits {
                                        title_g.size().y
                                    } else {
                                        title_g.size().y + 4.0_f32 + folder_g.size().y
                                    };
                                    let (tr, _) = ui.allocate_exact_size(
                                        Vec2::new(full_w, total_h),
                                        Sense::hover(),
                                    );
                                    let last_y_off = title_g
                                        .rows
                                        .last()
                                        .map(|r| r.rect.min.y)
                                        .unwrap_or(0.0_f32);
                                    ui.painter().galley(
                                        Pos2::new(snap(tr.left()), snap(tr.top())),
                                        title_g,
                                        heading_col,
                                    );
                                    if inline_fits {
                                        let fy = snap(tr.top() + last_y_off + t_base - f_base);
                                        let fx = snap(tr.left() + last_line_w + gap_x);
                                        ui.painter().galley(Pos2::new(fx, fy), folder_g, muted_col);
                                    } else {
                                        let fy = snap(tr.bottom() - folder_g.size().y);
                                        ui.painter().galley(
                                            Pos2::new(snap(tr.left()), fy),
                                            folder_g,
                                            muted_col,
                                        );
                                    }
                                }
                            }
                            ui.add_space(10.0_f32);

                            // Word-wrapped metadata rows aligned on true alphabetic baseline (matches CSS items-baseline)
                            let paint_kv_row = |ui: &mut Ui, pairs: &[(&str, String)]| {
                                let key_font = sans_bold(11.0_f32);
                                let val_font = mono_font(11.0_f32);
                                let kv_gap = 5.0_f32;
                                let pair_gap = 16.0_f32;
                                let line_h = 16.0_f32;
                                let line_gap = 2.0_f32;

                                let (key_base, val_base, cap_h, space_w) = {
                                    let p = ui.painter();
                                    let rk = p.layout_no_wrap("H".into(), key_font.clone(), strong_col);
                                    let rv = p.layout_no_wrap("H".into(), val_font.clone(), muted_col);
                                    let kb = if rk.mesh_bounds.height() > 0.0_f32 {
                                        rk.mesh_bounds.bottom()
                                    } else {
                                        rk.size().y
                                    };
                                    let vb = if rv.mesh_bounds.height() > 0.0_f32 {
                                        rv.mesh_bounds.bottom()
                                    } else {
                                        rv.size().y
                                    };
                                    let ch = rk.mesh_bounds.height().max(rv.mesh_bounds.height()).max(8.0_f32);
                                    let sw = p.layout_no_wrap(" ".into(), val_font.clone(), muted_col).size().x.max(4.0_f32);
                                    (kb, vb, ch, sw)
                                };

                                let mut lines: Vec<Vec<(bool, std::sync::Arc<egui::Galley>, f32)>> = vec![Vec::new()];
                                let mut x = 0.0_f32;
                                for (k, v) in pairs {
                                    let kg = ui.painter().layout_no_wrap((*k).to_string(), key_font.clone(), strong_col);
                                    let words: Vec<&str> = v.split(' ').filter(|w| !w.is_empty()).collect();
                                    let first_w = words.first().map(|w| {
                                        ui.painter().layout_no_wrap((*w).to_string(), val_font.clone(), muted_col).size().x
                                    }).unwrap_or(0.0_f32);
                                    let min_pair_w = kg.size().x + if words.is_empty() { 0.0_f32 } else { kv_gap + first_w };
                                    if x > 0.0_f32 && x + min_pair_w > full_w {
                                        lines.push(Vec::new());
                                        x = 0.0_f32;
                                    }
                                    let kw = kg.size().x;
                                    if let Some(line) = lines.last_mut() {
                                        line.push((true, kg, x));
                                    }
                                    x += kw;
                                    if !words.is_empty() {
                                        x += kv_gap;
                                    }
                                    for (wi, w) in words.iter().enumerate() {
                                        let wg = ui.painter().layout_no_wrap((*w).to_string(), val_font.clone(), muted_col);
                                        let ww = wg.size().x;
                                        if wi > 0 {
                                            if x + space_w + ww > full_w && x > 0.0_f32 {
                                                lines.push(Vec::new());
                                                x = 0.0_f32;
                                            } else {
                                                x += space_w;
                                            }
                                        }
                                        if let Some(line) = lines.last_mut() {
                                            line.push((false, wg, x));
                                        }
                                        x += ww;
                                    }
                                    x += pair_gap;
                                }

                                let n_lines = lines.len().max(1) as f32;
                                let total_h = n_lines * line_h + (n_lines - 1.0_f32) * line_gap;
                                let (r, _) = ui.allocate_exact_size(Vec2::new(full_w, total_h), Sense::hover());
                                let baseline_off = ((line_h + cap_h) * 0.5_f32).round();
                                for (li, line) in lines.into_iter().enumerate() {
                                    let baseline_y = snap(r.top() + (li as f32) * (line_h + line_gap) + baseline_off);
                                    for (is_key, g, gx) in line {
                                        let y = snap(baseline_y - if is_key { key_base } else { val_base });
                                        let col = if is_key { strong_col } else { muted_col };
                                        ui.painter().galley(Pos2::new(snap(r.left() + gx), y), g, col);
                                    }
                                }
                            };

                            paint_kv_row(
                                ui,
                                &[
                                    ("Version", meta.mc_version.clone()),
                                    ("Loader", meta.loader.clone()),
                                    (
                                        "DataVersion",
                                        if meta.data_version > 0 {
                                            meta.data_version.to_string()
                                        } else {
                                            "—".into()
                                        },
                                    ),
                                    ("Mods", report_indices.len().to_string()),
                                ],
                            );
                            ui.add_space(4.0_f32);
                            paint_kv_row(
                                ui,
                                &[
                                    ("Dimensions", meta.dimensions.join(", ")),
                                    ("Chunks", format_commas(meta.total_chunks_scanned as u64)),
                                    (
                                        "Block Entities",
                                        format_commas(meta.total_block_entities_scanned as u64),
                                    ),
                                ],
                            );
                            if !meta.sibling_folders.is_empty()
                                || !meta.skipped_binary_caches.is_empty()
                            {
                                ui.add_space(4.0_f32);
                                let mut row3 = Vec::new();
                                if !meta.sibling_folders.is_empty() {
                                    row3.push(("Sibling folders", meta.sibling_folders.join(", ")));
                                }
                                if !meta.skipped_binary_caches.is_empty() {
                                    row3.push((
                                        "Caches detected (skipped)",
                                        meta.skipped_binary_caches.join(", "),
                                    ));
                                }
                                paint_kv_row(ui, &row3);
                            }

                            ui.add_space(16.0_f32);
                            let (hr, _) =
                                ui.allocate_exact_size(Vec2::new(full_w, 1.0_f32), Sense::hover());
                            ui.painter().rect_filled(snap_rect(hr), Rounding::ZERO, divider_col);
                            ui.add_space(16.0_f32);

                            if present_buckets.is_empty() {
                                ui.label(
                                    RichText::new("No mods match the current filter.")
                                        .font(sans_font(13.0_f32))
                                        .color(muted_col),
                                );
                            }

                            let vis_top = viewport.top() - 420.0_f32;
                            let vis_bot = viewport.bottom() + 420.0_f32;
                            let mut card_index = 0usize;
                            let mut scroll_target: Option<(f32, f32)> = None;
                            let want_mod = self.scroll_to_mod.take();
                            let want_bucket = self.scroll_to_bucket.take();

                            for bucket in present_buckets {
                                let item_indices: Vec<usize> = report_indices
                                    .iter()
                                    .copied()
                                    .filter(|&i| self.mods[i].bucket == bucket)
                                    .collect();
                                if item_indices.is_empty() {
                                    continue;
                                }

                                // Dashed section divider (22px + 12px gap)
                                let sec_rel_y = ui.cursor().top() - origin_y;
                                if want_bucket == Some(bucket) {
                                    scroll_target = Some((sec_rel_y, 34.0_f32));
                                }
                                let (sec_r, _) = ui.allocate_exact_size(
                                    Vec2::new(full_w, 22.0_f32),
                                    Sense::hover(),
                                );
                                if sec_rel_y + 22.0_f32 >= vis_top && sec_rel_y <= vis_bot {
                                    let part_lbl =
                                        format!("{} ({})", bucket.part_label(), item_indices.len());
                                    let lbl_g = ui.painter().layout_no_wrap(
                                        part_lbl.clone(),
                                        mono_font(10.5_f32),
                                        muted_col,
                                    );
                                    let half_line =
                                        ((sec_r.width() - lbl_g.size().x) * 0.5_f32 - 12.0_f32)
                                            .max(0.0_f32);
                                    let cy = snap(sec_r.center().y);
                                    let ly = cy + 0.5_f32;
                                    let dash = 4.0_f32;
                                    let gap = 4.0_f32;
                                    let mut lx = sec_r.left();
                                    while lx + 1.0_f32 < sec_r.left() + half_line {
                                        let ex = (lx + dash).min(sec_r.left() + half_line);
                                        ui.painter().line_segment(
                                            [Pos2::new(lx, ly), Pos2::new(ex, ly)],
                                            stroke1(divider_col),
                                        );
                                        lx += dash + gap;
                                    }
                                    paint_text_vcentered(
                                        ui.painter(),
                                        sec_r.center().x,
                                        cy,
                                        Align::Center,
                                        part_lbl,
                                        mono_font(10.5_f32),
                                        muted_col,
                                    );
                                    let mut rx = sec_r.right() - half_line;
                                    while rx + 1.0_f32 < sec_r.right() {
                                        let ex = (rx + dash).min(sec_r.right());
                                        ui.painter().line_segment(
                                            [Pos2::new(rx, ly), Pos2::new(ex, ly)],
                                            stroke1(divider_col),
                                        );
                                        rx += dash + gap;
                                    }
                                }
                                ui.add_space(12.0_f32);

                                let (hdr_bg, hdr_border, accent_col) =
                                    bucket_styles(bucket, is_light);
                                for mod_idx in item_indices {
                                    card_index += 1;
                                    let m = &self.mods[mod_idx];
                                    let card_rel_y = ui.cursor().top() - origin_y;
                                    let est_h = self
                                        .card_heights
                                        .get(&m.id)
                                        .copied()
                                        .unwrap_or_else(|| estimate_card_height(m, is_light));
                                    if want_mod.as_deref() == Some(m.id.as_str()) {
                                        scroll_target = Some((card_rel_y, est_h));
                                    }

                                    let is_visible =
                                        card_rel_y + est_h >= vis_top && card_rel_y <= vis_bot;
                                    if !is_visible {
                                        ui.allocate_exact_size(
                                            Vec2::new(full_w, est_h),
                                            Sense::hover(),
                                        );
                                        ui.add_space(14.0_f32);
                                        continue;
                                    }

                                    let is_focused =
                                        self.focused_id.as_deref() == Some(m.id.as_str());
                                    let card_border = if is_focused {
                                        if is_light {
                                            C_N950
                                        } else {
                                            C_WHITE
                                        }
                                    } else if is_light {
                                        C_N300
                                    } else {
                                        C_N800
                                    };

                                    let card_resp = Frame::none()
                                        .fill(bg)
                                        .inner_margin(Margin::same(1.0_f32))
                                        .show(ui, |ui| {
                                            let inner_w = full_w - 2.0_f32;
                                            ui.set_width(inner_w);
                                            ui.spacing_mut().item_spacing.y = 0.0_f32;

                                            // Card Header Bar (manual cap-height vcentered text)
                                            let hdr_h = if is_light { 30.0_f32 } else { 34.0_f32 };
                                            let (ch_r, _) = ui.allocate_exact_size(
                                                Vec2::new(inner_w, hdr_h),
                                                Sense::hover(),
                                            );
                                            let ch = snap_rect(ch_r);
                                            let ch_cy = snap(ch.center().y);
                                            let p = ui.painter();
                                            p.rect_filled(ch, Rounding::ZERO, hdr_bg);
                                            let hb_y = snap(ch.bottom()) - 0.5_f32;
                                            p.line_segment(
                                                [Pos2::new(ch.left(), hb_y), Pos2::new(ch.right(), hb_y)],
                                                stroke1(hdr_border),
                                            );

                                            let hit_word = if m.total_hits == 1 {
                                                "hit"
                                            } else {
                                                "hits"
                                            };
                                            let right_txt = format!(
                                                "{} · {} {hit_word}",
                                                bucket.label(),
                                                format_commas(m.total_hits as u64)
                                            );
                                            let right_w = p
                                                .layout_no_wrap(
                                                    right_txt.clone(),
                                                    mono_font(10.5_f32),
                                                    muted_col,
                                                )
                                                .size()
                                                .x;
                                            let right_x = snap(ch.right() - 14.0_f32);
                                            paint_text_vcentered(
                                                p,
                                                right_x,
                                                ch_cy,
                                                Align::Max,
                                                right_txt,
                                                mono_font(10.5_f32),
                                                muted_col,
                                            );

                                            let mut lx = snap(ch.left() + 14.0_f32);
                                            let limit_x = right_x - right_w - 14.0_f32;
                                            let title_txt = if is_light {
                                                format!("#{card_index} · {}", m.display_name)
                                            } else {
                                                format!(
                                                    "#{card_index} · {}",
                                                    m.display_name.to_ascii_uppercase()
                                                )
                                            };
                                            let title_font = if is_light {
                                                sans_bold(11.0_f32)
                                            } else {
                                                mono_font(11.0_f32)
                                            };
                                            let title_disp = truncate_to_width(
                                                p,
                                                &title_txt,
                                                &title_font,
                                                (limit_x - lx).max(40.0_f32),
                                            );
                                            let title_w = p
                                                .layout_no_wrap(
                                                    title_disp.clone(),
                                                    title_font.clone(),
                                                    accent_col,
                                                )
                                                .size()
                                                .x;
                                            paint_text_vcentered(
                                                p,
                                                lx,
                                                ch_cy,
                                                Align::Min,
                                                title_disp,
                                                title_font,
                                                accent_col,
                                            );
                                            lx += title_w + 10.0_f32;

                                            let id_ver = match m.detected_version {
                                                Some(ref v) => format!("{}@{v}", m.id),
                                                None => m.id.clone(),
                                            };
                                            if lx + 24.0_f32 < limit_x {
                                                let id_disp = truncate_to_width(
                                                    p,
                                                    &id_ver,
                                                    &mono_font(10.5_f32),
                                                    limit_x - lx,
                                                );
                                                let id_w = p
                                                    .layout_no_wrap(
                                                        id_disp.clone(),
                                                        mono_font(10.5_f32),
                                                        muted_col,
                                                    )
                                                    .size()
                                                    .x;
                                                paint_text_vcentered(
                                                    p,
                                                    lx,
                                                    ch_cy,
                                                    Align::Min,
                                                    id_disp,
                                                    mono_font(10.5_f32),
                                                    muted_col,
                                                );
                                                lx += id_w + 10.0_f32;
                                            }
                                            if m.is_client_only && lx + 90.0_f32 < limit_x {
                                                paint_text_vcentered(
                                                    p,
                                                    lx,
                                                    ch_cy,
                                                    Align::Min,
                                                    "client-only optional",
                                                    mono_font(10.0_f32),
                                                    if is_light {
                                                        C_AMBER_TEXT
                                                    } else {
                                                        C_N400
                                                    },
                                                );
                                            }

                                            // Card Body
                                            Frame::none()
                                                .inner_margin(Margin::symmetric(
                                                    if is_light { 14.0_f32 } else { 16.0_f32 },
                                                    if is_light { 10.0_f32 } else { 12.0_f32 },
                                                ))
                                                .show(ui, |ui| {
                                                    let body_w = ui.available_width();
                                                    let gap_y =
                                                        if is_light { 10.0_f32 } else { 12.0_f32 };
                                                    ui.spacing_mut().item_spacing.y = gap_y;

                                                    if let Some(link) =
                                                        m.modrinth.as_ref().or(m.curseforge.as_ref())
                                                    {
                                                        if !link.summary.is_empty() {
                                                            ui.label(
                                                                RichText::new(link.summary.as_str())
                                                                    .font(sans_font(13.0_f32))
                                                                    .color(body_col),
                                                            );
                                                        }
                                                    }

                                                    // Links row
                                                    let (links_r, _) = ui.allocate_exact_size(
                                                        Vec2::new(body_w, 18.0_f32),
                                                        Sense::hover(),
                                                    );
                                                    let lcy = snap(links_r.center().y);
                                                    let mut kx = snap(links_r.left());
                                                    let mut any_link = false;
                                                    for (site_label, link_opt) in [
                                                        ("Modrinth", m.modrinth.as_ref()),
                                                        ("CurseForge", m.curseforge.as_ref()),
                                                    ] {
                                                        if let Some(link) = link_opt {
                                                            any_link = true;
                                                            let gw = ui
                                                                .painter()
                                                                .layout_no_wrap(
                                                                    site_label.into(),
                                                                    sans_font(12.0_f32),
                                                                    link_col,
                                                                )
                                                                .size()
                                                                .x;
                                                            let lr = Rect::from_min_size(
                                                                Pos2::new(kx, links_r.top()),
                                                                Vec2::new(gw + 15.0_f32, 18.0_f32),
                                                            );
                                                            let lresp = ui.interact(
                                                                lr,
                                                                Id::new((
                                                                    "ext_link",
                                                                    m.id.as_str(),
                                                                    site_label,
                                                                )),
                                                                Sense::click(),
                                                            );
                                                            if lresp.hovered() {
                                                                ui.ctx().set_cursor_icon(
                                                                    CursorIcon::PointingHand,
                                                                );
                                                            }
                                                            let lc = if lresp.hovered() {
                                                                link_hover
                                                            } else {
                                                                link_col
                                                            };
                                                            paint_text_vcentered(
                                                                ui.painter(),
                                                                lr.left(),
                                                                lcy,
                                                                Align::Min,
                                                                site_label,
                                                                sans_font(12.0_f32),
                                                                lc,
                                                            );
                                                            let uy = snap(lcy + 6.5_f32) + 0.5_f32;
                                                            ui.painter().line_segment(
                                                                [
                                                                    Pos2::new(lr.left(), uy),
                                                                    Pos2::new(lr.left() + gw, uy),
                                                                ],
                                                                stroke1(lc),
                                                            );
                                                            draw_ext_link_icon(
                                                                ui.painter(),
                                                                Rect::from_center_size(
                                                                    Pos2::new(
                                                                        lr.right() - 5.5_f32,
                                                                        lcy,
                                                                    ),
                                                                    Vec2::splat(11.0_f32),
                                                                ),
                                                                lc,
                                                            );
                                                            if lresp.clicked() {
                                                                let _ = open::that(&link.url);
                                                            }
                                                            kx = lr.right() + 16.0_f32;
                                                        }
                                                    }
                                                    if !any_link {
                                                        paint_text_vcentered(
                                                            ui.painter(),
                                                            kx,
                                                            lcy,
                                                            Align::Min,
                                                            "No external page resolved yet",
                                                            mono_font(11.0_f32),
                                                            C_N500,
                                                        );
                                                    } else if let Some(link) =
                                                        m.modrinth.as_ref().or(m.curseforge.as_ref())
                                                    {
                                                        let dl = if link.downloads > 0 {
                                                            format!(
                                                                " · {} downloads",
                                                                format_commas(link.downloads)
                                                            )
                                                        } else {
                                                            String::new()
                                                        };
                                                        paint_text_vcentered(
                                                            ui.painter(),
                                                            kx,
                                                            lcy,
                                                            Align::Min,
                                                            format!(
                                                                "match: {}{dl}",
                                                                link.match_confidence
                                                            ),
                                                            mono_font(10.5_f32),
                                                            C_N500,
                                                        );
                                                    }

                                                    // Bordered 4-column Evidence Table (crisp inside strokes)
                                                    if !m.evidence.is_empty() {
                                                        let c_src = (body_w * 0.16_f32)
                                                            .clamp(112.0_f32, 165.0_f32);
                                                        let c_loc = (body_w * 0.25_f32)
                                                            .clamp(150.0_f32, 270.0_f32);
                                                        let c_hits = 62.0_f32;
                                                        let c_samp =
                                                            (body_w - c_src - c_loc - c_hits)
                                                                .max(120.0_f32);
                                                        let cols = [c_src, c_loc, c_hits, c_samp];
                                                        let tbl_border =
                                                            if is_light { C_N300 } else { C_N800 };
                                                        let th_bg =
                                                            if is_light { C_N100 } else { C_N950 };
                                                        let th_fg =
                                                            if is_light { C_N900 } else { C_N200 };
                                                        let td_src = if is_light {
                                                            Color32::from_rgb(38, 38, 38)
                                                        } else {
                                                            C_N300
                                                        };
                                                        let td_loc =
                                                            if is_light { C_N700 } else { C_N400 };
                                                        let td_samp =
                                                            if is_light { C_N700 } else { C_N300 };

                                                        ui.vertical(|ui| {
                                                            ui.spacing_mut().item_spacing.y = 0.0_f32;
                                                            let th_h = 28.0_f32;
                                                            let (thr, _) = ui.allocate_exact_size(
                                                                Vec2::new(body_w, th_h),
                                                                Sense::hover(),
                                                            );
                                                            let thr_s = snap_rect(thr);
                                                            let p = ui.painter();
                                                            p.rect_filled(
                                                                thr_s,
                                                                Rounding::ZERO,
                                                                th_bg,
                                                            );
                                                            stroke_inside(p, thr_s, tbl_border);
                                                            let th_cy = snap(thr_s.center().y);
                                                            let mut cx = thr_s.left();
                                                            for (ci, (lbl, cw)) in [
                                                                "Source", "Location", "Hits",
                                                                "Samples",
                                                            ]
                                                            .iter()
                                                            .zip(cols.iter())
                                                            .enumerate()
                                                            {
                                                                if ci > 0 {
                                                                    let vx = snap(cx) + 0.5_f32;
                                                                    p.line_segment(
                                                                        [
                                                                            Pos2::new(
                                                                                vx,
                                                                                thr_s.top(),
                                                                            ),
                                                                            Pos2::new(
                                                                                vx,
                                                                                thr_s.bottom(),
                                                                            ),
                                                                        ],
                                                                        stroke1(tbl_border),
                                                                    );
                                                                }
                                                                if ci == 2 {
                                                                    paint_text_vcentered(
                                                                        p,
                                                                        cx + *cw - 10.0_f32,
                                                                        th_cy,
                                                                        Align::Max,
                                                                        *lbl,
                                                                        sans_bold(12.0_f32),
                                                                        th_fg,
                                                                    );
                                                                } else {
                                                                    paint_text_vcentered(
                                                                        p,
                                                                        cx + 10.0_f32,
                                                                        th_cy,
                                                                        Align::Min,
                                                                        *lbl,
                                                                        sans_bold(12.0_f32),
                                                                        th_fg,
                                                                    );
                                                                }
                                                                cx += *cw;
                                                            }

                                                            let (b_src, b_loc, b_samp) = {
                                                                let p = ui.painter();
                                                                (
                                                                    font_baseline_offset(p, sans_font(12.0_f32)),
                                                                    font_baseline_offset(p, mono_font(11.0_f32)),
                                                                    font_baseline_offset(p, mono_font(10.5_f32)),
                                                                )
                                                            };
                                                            let base_max = b_src.max(b_loc).max(b_samp);
                                                            let dy0 = base_max - b_src;
                                                            let dy1 = base_max - b_loc;
                                                            let dy3 = base_max - b_samp;

                                                            for (ei, ev) in
                                                                m.evidence.iter().enumerate()
                                                            {
                                                                let samp_txt = ev.samples.join(", ");
                                                                let g0 = ui.painter().layout(
                                                                    ev.source.clone(),
                                                                    sans_font(12.0_f32),
                                                                    td_src,
                                                                    (c_src - 20.0_f32).max(20.0_f32),
                                                                );
                                                                let g1 = ui.painter().layout(
                                                                    ev.location.clone(),
                                                                    mono_font(11.0_f32),
                                                                    td_loc,
                                                                    (c_loc - 20.0_f32).max(20.0_f32),
                                                                );
                                                                let g2 = ui.painter().layout_no_wrap(
                                                                    ev.hit_count.to_string(),
                                                                    mono_font(11.0_f32),
                                                                    td_src,
                                                                );
                                                                let g3 = ui.painter().layout(
                                                                    samp_txt,
                                                                    mono_font(10.5_f32),
                                                                    td_samp,
                                                                    (c_samp - 20.0_f32)
                                                                        .max(20.0_f32),
                                                                );
                                                                let content_h = (dy0 + g0.size().y)
                                                                    .max(dy1 + g1.size().y)
                                                                    .max(dy1 + g2.size().y)
                                                                    .max(dy3 + g3.size().y);
                                                                let rh = (content_h + 12.0_f32).ceil();
                                                                let (rr, _) = ui
                                                                    .allocate_exact_size(
                                                                        Vec2::new(body_w, rh),
                                                                        Sense::hover(),
                                                                    );
                                                                let rr_s = snap_rect(rr);
                                                                let rbg = if is_light {
                                                                    if ei % 2 == 1 {
                                                                        C_N50
                                                                    } else {
                                                                        C_WHITE
                                                                    }
                                                                } else {
                                                                    C_BLACK
                                                                };
                                                                let p = ui.painter();
                                                                p.rect_filled(
                                                                    rr_s,
                                                                    Rounding::ZERO,
                                                                    rbg,
                                                                );
                                                                // Draw left, right, bottom borders cleanly (avoid double horizontal line with row above)
                                                                let lx_b = snap(rr_s.left()) + 0.5_f32;
                                                                let rx_b = snap(rr_s.right()) - 0.5_f32;
                                                                let by_b = snap(rr_s.bottom()) - 0.5_f32;
                                                                p.line_segment(
                                                                    [Pos2::new(lx_b, rr_s.top()), Pos2::new(lx_b, rr_s.bottom())],
                                                                    stroke1(tbl_border),
                                                                );
                                                                p.line_segment(
                                                                    [Pos2::new(rx_b, rr_s.top()), Pos2::new(rx_b, rr_s.bottom())],
                                                                    stroke1(tbl_border),
                                                                );
                                                                p.line_segment(
                                                                    [Pos2::new(rr_s.left(), by_b), Pos2::new(rr_s.right(), by_b)],
                                                                    stroke1(tbl_border),
                                                                );

                                                                let baseline_y = snap(rr_s.top() + 6.0_f32 + base_max);
                                                                let mut x = rr_s.left();
                                                                p.galley(
                                                                    Pos2::new(
                                                                        snap(x + 10.0_f32),
                                                                        snap(baseline_y - b_src),
                                                                    ),
                                                                    g0,
                                                                    td_src,
                                                                );
                                                                x += c_src;
                                                                let vx1 = snap(x) + 0.5_f32;
                                                                p.line_segment(
                                                                    [Pos2::new(vx1, rr_s.top()), Pos2::new(vx1, rr_s.bottom())],
                                                                    stroke1(tbl_border),
                                                                );
                                                                p.galley(
                                                                    Pos2::new(
                                                                        snap(x + 10.0_f32),
                                                                        snap(baseline_y - b_loc),
                                                                    ),
                                                                    g1,
                                                                    td_loc,
                                                                );
                                                                x += c_loc;
                                                                let vx2 = snap(x) + 0.5_f32;
                                                                p.line_segment(
                                                                    [Pos2::new(vx2, rr_s.top()), Pos2::new(vx2, rr_s.bottom())],
                                                                    stroke1(tbl_border),
                                                                );
                                                                p.galley(
                                                                    Pos2::new(
                                                                        snap(
                                                                            x + c_hits
                                                                                - 10.0_f32
                                                                                - g2.size().x,
                                                                        ),
                                                                        snap(baseline_y - b_loc),
                                                                    ),
                                                                    g2,
                                                                    td_src,
                                                                );
                                                                x += c_hits;
                                                                let vx3 = snap(x) + 0.5_f32;
                                                                p.line_segment(
                                                                    [Pos2::new(vx3, rr_s.top()), Pos2::new(vx3, rr_s.bottom())],
                                                                    stroke1(tbl_border),
                                                                );
                                                                p.galley(
                                                                    Pos2::new(
                                                                        snap(x + 10.0_f32),
                                                                        snap(baseline_y - b_samp),
                                                                    ),
                                                                    g3,
                                                                    td_samp,
                                                                );
                                                            }
                                                        });
                                                    }
                                                });
                                        });
                                    stroke_inside(ui.painter(), card_resp.response.rect, card_border);
                                    self.card_heights
                                        .insert(m.id.clone(), card_resp.response.rect.height());
                                    ui.add_space(14.0_f32);
                                }
                            }

                            if let Some((target_rel_y, target_h)) = scroll_target {
                                ui.scroll_to_rect(
                                    Rect::from_min_size(
                                        Pos2::new(origin_x, origin_y + target_rel_y),
                                        Vec2::new(full_w, target_h),
                                    ),
                                    Some(Align::TOP),
                                );
                            }
                        });
                });
        });
    }

    fn render_proxy_dialog(&mut self, ctx: &Context) {
        if ctx.input(|i| i.key_pressed(Key::Escape)) {
            self.show_proxy = false;
            return;
        }
        let screen = ctx.screen_rect();
        Area::new(Id::new("proxy_scrim"))
            .order(Order::Middle)
            .fixed_pos(screen.min)
            .show(ctx, |ui| {
                let (r, resp) = ui.allocate_exact_size(screen.size(), Sense::click());
                ui.painter().rect_filled(
                    r,
                    Rounding::ZERO,
                    Color32::from_rgba_unmultiplied(0, 0, 0, 204),
                );
                if resp.clicked() {
                    self.show_proxy = false;
                }
            });

        let modal_w = 448.0_f32.min(screen.width() - 32.0_f32);
        Area::new(Id::new("proxy_modal"))
            .order(Order::Foreground)
            .anchor(Align2::CENTER_CENTER, Vec2::ZERO)
            .show(ctx, |ui| {
                Frame::none()
                    .fill(C_BLACK)
                    .stroke(stroke1(C_N700))
                    .show(ui, |ui| {
                        ui.set_width(modal_w);
                        ui.spacing_mut().item_spacing.y = 0.0_f32;
                        let (hr, _) =
                            ui.allocate_exact_size(Vec2::new(modal_w, 48.0_f32), Sense::hover());
                        ui.painter().line_segment(
                            [Pos2::new(hr.left(), hr.bottom()), Pos2::new(hr.right(), hr.bottom())],
                            stroke1(C_N800),
                        );
                        ui.painter().text(
                            Pos2::new(hr.left() + 16.0_f32, snap(hr.center().y) - 0.5_f32),
                            Align2::LEFT_CENTER,
                            "Resolver Settings",
                            sans_bold(14.0_f32),
                            C_WHITE,
                        );
                        let xr = Rect::from_center_size(
                            Pos2::new(hr.right() - 24.0_f32, snap(hr.center().y)),
                            Vec2::splat(22.0_f32),
                        );
                        let xresp = ui.interact(xr, Id::new("proxy_close_x"), Sense::click());
                        if xresp.hovered() {
                            ctx.set_cursor_icon(CursorIcon::PointingHand);
                        }
                        draw_close_x(
                            ui.painter(),
                            xr.center(),
                            10.0_f32,
                            if xresp.hovered() { C_WHITE } else { C_N400 },
                        );
                        if xresp.clicked() {
                            self.show_proxy = false;
                        }

                        Frame::none().inner_margin(Margin::same(16.0_f32)).show(ui, |ui| {
                            ui.spacing_mut().item_spacing.y = 0.0_f32;
                            ui.label(
                                RichText::new("CurseForge Proxy URL (optional)")
                                    .font(sans_font(12.0_f32))
                                    .color(C_N300),
                            );
                            ui.add_space(6.0_f32);
                            let proxy_input_id = Id::new("proxy_url_input");
                            let (ir, ir_resp) = ui.allocate_exact_size(
                                Vec2::new(ui.available_width(), 32.0_f32),
                                Sense::hover(),
                            );
                            let ir = snap_rect(ir);
                            if ir_resp.hovered() {
                                ctx.set_cursor_icon(CursorIcon::Text);
                            }
                            ui.painter().rect_filled(ir, Rounding::ZERO, C_BLACK);
                            let pf = mono_font(11.0_f32);
                            let pr = centered_singleline_rect(ui, ir, 10.0_f32, 10.0_f32, &pf);
                            let te_out = ui.allocate_new_ui(
                                UiBuilder::new().max_rect(pr),
                                |ui| {
                                    ui.spacing_mut().interact_size.y = 0.0_f32;
                                    // Hide egui's row-height-bound caret so we can paint an independently centered 1px white caret.
                                    ui.visuals_mut().text_cursor.stroke = Stroke::NONE;
                                    TextEdit::singleline(&mut self.proxy_draft)
                                        .id(proxy_input_id)
                                        .frame(false)
                                        .margin(Margin::ZERO)
                                        .font(pf.clone())
                                        .text_color(C_WHITE)
                                        .hint_text(
                                            RichText::new("https://your-proxy.example.com/v1")
                                                .font(pf)
                                                .color(C_N600),
                                        )
                                        .desired_width(f32::INFINITY)
                                        .show(ui)
                                },
                            ).inner;
                            let te_resp = &te_out.response;
                            if ir_resp.hovered()
                                && !te_resp.hovered()
                                && ctx.input(|i| i.pointer.primary_pressed())
                            {
                                ctx.memory_mut(|m| m.request_focus(proxy_input_id));
                            }
                            let focused =
                                te_resp.has_focus() || ctx.memory(|m| m.has_focus(proxy_input_id));
                            if focused {
                                if let Some(range) = te_out.cursor_range {
                                    let blink = (ctx.input(|i| i.time) / 0.53_f64).floor() as i64;
                                    if blink % 2 == 0 {
                                        let cursor_rect =
                                            te_out.galley.pos_from_cursor(&range.primary);
                                        let cx = snap(
                                            (te_out.galley_pos.x + cursor_rect.min.x)
                                                .clamp(pr.left(), pr.right()),
                                        );
                                        let cy_mid = ir.center().y;
                                        let caret_half = 7.0_f32;
                                        ui.painter().line_segment(
                                            [
                                                Pos2::new(cx, snap(cy_mid - caret_half)),
                                                Pos2::new(cx, snap(cy_mid + caret_half)),
                                            ],
                                            Stroke::new(1.0_f32, C_WHITE),
                                        );
                                    }
                                    ctx.request_repaint_after(std::time::Duration::from_millis(530));
                                }
                                stroke_inside(ui.painter(), ir, C_N500);
                                stroke_inside(ui.painter(), ir.expand(2.0_f32), C_WHITE);
                            } else if ir_resp.hovered() {
                                stroke_inside(ui.painter(), ir, C_N600);
                            } else {
                                stroke_inside(ui.painter(), ir, C_N800);
                            }
                            ui.add_space(13.0_f32);
                            let mut helper_job = LayoutJob::default();
                            helper_job.wrap.max_width = ui.available_width();
                            let mut helper_norm = TextFormat::simple(sans_font(11.0_f32), C_N500);
                            helper_norm.line_height = Some(17.875_f32);
                            let mut helper_code = TextFormat::simple(mono_font(11.0_f32), C_N300);
                            helper_code.line_height = Some(17.875_f32);
                            helper_job.append(
                                "Modrinth resolves directly without credentials. Leave blank to skip CurseForge safely, or supply a proxy exposing ",
                                0.0_f32,
                                helper_norm.clone(),
                            );
                            helper_job.append("/mods/search", 0.0_f32, helper_code);
                            helper_job.append(".", 0.0_f32, helper_norm);
                            ui.label(helper_job);
                            ui.add_space(16.0_f32);
                            let (dl, _) = ui.allocate_exact_size(
                                Vec2::new(ui.available_width(), 1.0_f32),
                                Sense::hover(),
                            );
                            ui.painter().rect_filled(dl, Rounding::ZERO, C_N900);
                            ui.add_space(8.0_f32);

                            ui.horizontal(|ui| {
                                if sharp_button(
                                    ui,
                                    "Clear Cache",
                                    32.0_f32,
                                    10.0_f32,
                                    sans_font(12.0_f32),
                                    BtnStyle::Subtle,
                                    BtnIcon::None,
                                    true,
                                    None,
                                )
                                .clicked()
                                {
                                    clear_lookup_cache();
                                    self.cache_notice =
                                        Some("Lookup cache cleared (0 mods, 0.0 KB).".into());
                                }
                                ui.with_layout(Layout::right_to_left(Align::Center), |ui| {
                                    ui.spacing_mut().item_spacing.x = 8.0_f32;
                                    if sharp_button(
                                        ui,
                                        "Save",
                                        32.0_f32,
                                        14.0_f32,
                                        sans_font(12.0_f32),
                                        BtnStyle::PrimaryWhite,
                                        BtnIcon::None,
                                        true,
                                        None,
                                    )
                                    .clicked()
                                    {
                                        self.set_proxy_url(self.proxy_draft.clone());
                                        self.show_proxy = false;
                                    }
                                    if self.metadata.is_some()
                                        && sharp_button(
                                            ui,
                                            "Save & Re-resolve",
                                            32.0_f32,
                                            12.0_f32,
                                            sans_font(12.0_f32),
                                            BtnStyle::OutlineInvert,
                                            BtnIcon::None,
                                            true,
                                            None,
                                        )
                                        .clicked()
                                    {
                                        self.set_proxy_url(self.proxy_draft.clone());
                                        self.resolve_current(ctx.clone());
                                        self.show_proxy = false;
                                    }
                                });
                            });
                            if let Some(ref cn) = self.cache_notice {
                                ui.add_space(16.0_f32);
                                ui.label(
                                    RichText::new(cn.as_str())
                                        .font(mono_font(11.0_f32))
                                        .color(C_N500),
                                );
                            }
                        });
                    });
            });
    }

    fn render_context_menu(&mut self, ctx: &Context, now: f64) {
        let Some(menu) = self.menu.take() else {
            return;
        };
        let mut keep_open = true;
        let mut picked: Option<ContextAction> = None;
        let menu_w = 224.0_f32;
        let est_h: f32 = menu
            .items
            .iter()
            .map(|it| match it {
                MenuItem::Separator => 9.0_f32,
                MenuItem::Action { .. } => 28.0_f32,
            })
            .sum::<f32>()
            + 8.0_f32;
        let screen = ctx.screen_rect();
        let x = menu.pos.x.min(screen.right() - menu_w - 8.0_f32).max(8.0_f32);
        let y = menu.pos.y.min(screen.bottom() - est_h - 8.0_f32).max(8.0_f32);

        let area_resp = Area::new(Id::new("sharp_context_menu"))
            .order(Order::Tooltip)
            .fixed_pos(Pos2::new(x, y))
            .show(ctx, |ui| {
                Frame::none()
                    .fill(C_BLACK)
                    .stroke(stroke1(C_N700))
                    .inner_margin(Margin::symmetric(0.0_f32, 4.0_f32))
                    .show(ui, |ui| {
                        ui.set_min_width(menu_w);
                        ui.spacing_mut().item_spacing.y = 0.0_f32;
                        for it in menu.items.iter() {
                            match it {
                                MenuItem::Separator => {
                                    let (sr, _) = ui.allocate_exact_size(
                                        Vec2::new(menu_w, 9.0_f32),
                                        Sense::hover(),
                                    );
                                    let ly = snap(sr.center().y) + 0.5_f32;
                                    ui.painter().line_segment(
                                        [Pos2::new(sr.left(), ly), Pos2::new(sr.right(), ly)],
                                        stroke1(C_N800),
                                    );
                                }
                                MenuItem::Action {
                                    label,
                                    hint,
                                    checked,
                                    disabled,
                                    action,
                                } => {
                                    let (rr, rresp) = ui.allocate_exact_size(
                                        Vec2::new(menu_w, 28.0_f32),
                                        if *disabled { Sense::hover() } else { Sense::click() },
                                    );
                                    let hovered = !*disabled && rresp.hovered();
                                    if hovered {
                                        ctx.set_cursor_icon(CursorIcon::PointingHand);
                                    }
                                    let (bg, fg, hcol) = if *disabled {
                                        (C_BLACK, C_N600, C_N700)
                                    } else if hovered {
                                        (C_WHITE, C_BLACK, C_N700)
                                    } else {
                                        (C_BLACK, C_N200, C_N500)
                                    };
                                    ui.painter().rect_filled(rr, Rounding::ZERO, bg);
                                    let cy = snap(rr.center().y);
                                    if *checked {
                                        draw_check_mark(
                                            ui.painter(),
                                            Rect::from_center_size(
                                                Pos2::new(rr.left() + 18.0_f32, cy),
                                                Vec2::splat(11.0_f32),
                                            ),
                                            fg,
                                            2.0_f32,
                                        );
                                    }
                                    paint_text_vcentered(
                                        ui.painter(),
                                        rr.left() + 30.0_f32,
                                        cy,
                                        Align::Min,
                                        label.as_str(),
                                        sans_font(12.0_f32),
                                        fg,
                                    );
                                    if let Some(h) = hint {
                                        paint_text_vcentered(
                                            ui.painter(),
                                            rr.right() - 12.0_f32,
                                            cy,
                                            Align::Max,
                                            *h,
                                            mono_font(10.0_f32),
                                            hcol,
                                        );
                                    }
                                    if !*disabled && rresp.clicked() {
                                        picked = Some(match action {
                                            ContextAction::ExportMarkdown => {
                                                ContextAction::ExportMarkdown
                                            }
                                            ContextAction::ToggleTone => ContextAction::ToggleTone,
                                            ContextAction::ToggleHideClientOnly => {
                                                ContextAction::ToggleHideClientOnly
                                            }
                                            ContextAction::BrowseFolder => {
                                                ContextAction::BrowseFolder
                                            }
                                            ContextAction::ImportZip => ContextAction::ImportZip,
                                            ContextAction::OpenProxy => ContextAction::OpenProxy,
                                            ContextAction::FocusMod(s) => {
                                                ContextAction::FocusMod(s.clone())
                                            }
                                            ContextAction::ToggleSelectMod(s) => {
                                                ContextAction::ToggleSelectMod(s.clone())
                                            }
                                            ContextAction::CopyText(s) => {
                                                ContextAction::CopyText(s.clone())
                                            }
                                            ContextAction::OpenUrl(s) => {
                                                ContextAction::OpenUrl(s.clone())
                                            }
                                        });
                                        keep_open = false;
                                    }
                                }
                            }
                        }
                    });
            });

        let clicked_outside = ctx.input(|i| {
            i.pointer.primary_clicked()
                && i.pointer
                    .interact_pos()
                    .map_or(false, |pos| !area_resp.response.rect.contains(pos))
        });
        if clicked_outside || ctx.input(|i| i.key_pressed(Key::Escape)) {
            keep_open = false;
        }

        if let Some(act) = picked {
            self.execute_menu_action(act, ctx, now);
        } else if keep_open {
            self.menu = Some(menu);
        }
    }

    fn render_recent_dropdown(&mut self, ctx: &Context, now: f64) {
        if !self.recent_menu_open || self.recent_worlds.is_empty() {
            self.recent_menu_open = false;
            return;
        }
        let anchor = self.recent_anchor_pos.unwrap_or(Pos2::new(140.0_f32, 48.0_f32));
        let w = 300.0_f32;
        let screen = ctx.screen_rect();
        let x = anchor.x.min(screen.right() - w - 12.0_f32).max(12.0_f32);
        let y = anchor.y;
        let mut keep_open = true;
        let mut open_idx: Option<usize> = None;
        let mut remove_idx: Option<usize> = None;
        let mut clear_all = false;
        let snapshot = self.recent_worlds.clone();

        let area_resp = Area::new(Id::new("recent_worlds_popup"))
            .order(Order::Tooltip)
            .fixed_pos(Pos2::new(x, y))
            .show(ctx, |ui| {
                Frame::none()
                    .fill(C_BLACK)
                    .stroke(stroke1(C_N700))
                    .show(ui, |ui| {
                        ui.set_min_width(w);
                        ui.set_max_width(w);
                        ui.spacing_mut().item_spacing = Vec2::ZERO;

                        let (hdr_r, _) = ui.allocate_exact_size(Vec2::new(w, 28.0_f32), Sense::hover());
                        let hy = snap(hdr_r.bottom()) + 0.5_f32;
                        ui.painter().line_segment(
                            [Pos2::new(hdr_r.left(), hy), Pos2::new(hdr_r.right(), hy)],
                            stroke1(C_N800),
                        );
                        paint_text_vcentered(
                            ui.painter(),
                            hdr_r.left() + 12.0_f32,
                            snap(hdr_r.center().y),
                            Align::Min,
                            "RECENT WORLDS",
                            mono_font(10.0_f32),
                            C_N500,
                        );
                        let clr_r = Rect::from_min_size(
                            Pos2::new(hdr_r.right() - 46.0_f32, hdr_r.top() + 2.0_f32),
                            Vec2::new(38.0_f32, 24.0_f32),
                        );
                        let clr_resp = ui.interact(clr_r, Id::new("popup_recent_clear"), Sense::click());
                        if clr_resp.hovered() {
                            ctx.set_cursor_icon(CursorIcon::PointingHand);
                        }
                        paint_text_vcentered(
                            ui.painter(),
                            hdr_r.right() - 12.0_f32,
                            snap(hdr_r.center().y),
                            Align::Max,
                            "Clear",
                            mono_font(10.0_f32),
                            if clr_resp.hovered() { C_WHITE } else { C_N500 },
                        );
                        if clr_resp.clicked() {
                            clear_all = true;
                            keep_open = false;
                        }

                        for (idx, item) in snapshot.iter().enumerate() {
                            let row_h = 46.0_f32;
                            let (row_r, _) =
                                ui.allocate_exact_size(Vec2::new(w, row_h), Sense::hover());
                            let del_r = Rect::from_min_size(
                                Pos2::new(row_r.right() - 30.0_f32, row_r.top() + 8.0_f32),
                                Vec2::new(24.0_f32, 30.0_f32),
                            );
                            let main_r = Rect::from_min_max(
                                row_r.min,
                                Pos2::new(del_r.left(), row_r.bottom()),
                            );
                            let row_resp =
                                ui.interact(main_r, Id::new(("popup_recent_row", idx)), Sense::click());
                            let del_resp =
                                ui.interact(del_r, Id::new(("popup_recent_del", idx)), Sense::click());
                            let hov = row_resp.hovered() || del_resp.hovered();
                            if hov {
                                ctx.set_cursor_icon(CursorIcon::PointingHand);
                                ui.painter().rect_filled(row_r, Rounding::ZERO, C_N950);
                            }
                            if idx > 0 {
                                let dy = snap(row_r.top()) + 0.5_f32;
                                ui.painter().line_segment(
                                    [Pos2::new(row_r.left(), dy), Pos2::new(row_r.right(), dy)],
                                    stroke1(C_N900),
                                );
                            }
                            let text_max = (w - 46.0_f32).max(80.0_f32);
                            let title_fit = truncate_to_width(
                                ui.painter(),
                                item.level_name.as_str(),
                                &sans_font(12.0_f32),
                                text_max * 0.65_f32,
                            );
                            let (sans_base, sans_cap_mid) = {
                                let ref_s = ui.painter().layout_no_wrap("H".into(), sans_font(12.0_f32), C_WHITE);
                                if ref_s.mesh_bounds.height() > 0.0_f32 {
                                    (ref_s.mesh_bounds.bottom(), ref_s.mesh_bounds.center().y)
                                } else {
                                    (ref_s.size().y, ref_s.size().y * 0.5_f32)
                                }
                            };
                            let folder_base = font_baseline_offset(ui.painter(), mono_font(10.0_f32));
                            let title_col = if hov { C_WHITE } else { C_N200 };
                            let sans_g = ui.painter().layout_no_wrap(
                                title_fit.clone(),
                                sans_font(12.0_f32),
                                title_col,
                            );
                            let title_w = sans_g.size().x;
                            let row1_top = snap(row_r.top() + 15.0_f32 - sans_cap_mid);
                            let row1_baseline = row1_top + sans_base;
                            ui.painter().galley(
                                Pos2::new(snap(row_r.left() + 12.0_f32), row1_top),
                                sans_g,
                                title_col,
                            );
                            if !item.folder_name.is_empty() {
                                let rem_w = (text_max - title_w - 8.0_f32).max(24.0_f32);
                                let folder_fit = truncate_to_width(
                                    ui.painter(),
                                    item.folder_name.as_str(),
                                    &mono_font(10.0_f32),
                                    rem_w,
                                );
                                let folder_g = ui.painter().layout_no_wrap(
                                    folder_fit,
                                    mono_font(10.0_f32),
                                    C_N500,
                                );
                                ui.painter().galley(
                                    Pos2::new(
                                        snap(row_r.left() + 12.0_f32 + title_w + 8.0_f32),
                                        snap(row1_baseline - folder_base),
                                    ),
                                    folder_g,
                                    C_N500,
                                );
                            }
                            let sub = format!(
                                "{} · {} · {} mods",
                                item.mc_version, item.loader, item.mod_count
                            );
                            let sub_fit = truncate_to_width(
                                ui.painter(),
                                sub.as_str(),
                                &mono_font(10.0_f32),
                                text_max,
                            );
                            paint_text_vcentered(
                                ui.painter(),
                                row_r.left() + 12.0_f32,
                                snap(row_r.top() + 33.0_f32),
                                Align::Min,
                                sub_fit.as_str(),
                                mono_font(10.0_f32),
                                C_N500,
                            );
                            draw_close_x(
                                ui.painter(),
                                del_r.center(),
                                9.0_f32,
                                if del_resp.hovered() { C_WHITE } else { C_N600 },
                            );

                            if row_resp.clicked() {
                                open_idx = Some(idx);
                                keep_open = false;
                            } else if del_resp.clicked() {
                                remove_idx = Some(idx);
                            }
                        }
                    });
            });

        let clicked_outside = ctx.input(|i| {
            i.pointer.primary_clicked()
                && i.pointer
                    .interact_pos()
                    .map_or(false, |pos| !area_resp.response.rect.contains(pos))
        });
        if clicked_outside || ctx.input(|i| i.key_pressed(Key::Escape)) {
            keep_open = false;
        }
        if clear_all {
            self.clear_recent_worlds();
        } else if let Some(idx) = open_idx {
            self.open_recent_world(idx, ctx, now);
        } else if let Some(idx) = remove_idx {
            self.remove_recent_world(idx);
        } else {
            self.recent_menu_open = keep_open;
        }
    }

    fn render_saves_dropdown(&mut self, ctx: &Context, now: f64) {
        if !self.saves_menu_open {
            return;
        }
        let anchor = self.saves_anchor_pos.unwrap_or(Pos2::new(140.0_f32, 48.0_f32));
        let w = 340.0_f32;
        let screen = ctx.screen_rect();
        let x = anchor.x.min(screen.right() - w - 12.0_f32).max(12.0_f32);
        let y = anchor.y;
        let mut keep_open = true;
        let mut chosen_save: Option<PathBuf> = None;
        let mut add_folder_clicked = false;
        let mut rescan_clicked = false;

        let area_resp = Area::new(Id::new("detected_saves_popup"))
            .order(Order::Tooltip)
            .fixed_pos(Pos2::new(x, y))
            .show(ctx, |ui| {
                Frame::none()
                    .fill(C_BLACK)
                    .stroke(stroke1(C_N700))
                    .show(ui, |ui| {
                        ui.set_min_width(w);
                        ui.set_max_width(w);
                        ui.spacing_mut().item_spacing = Vec2::ZERO;

                        let (hdr_r, _) =
                            ui.allocate_exact_size(Vec2::new(w, 28.0_f32), Sense::hover());
                        let hy = snap(hdr_r.bottom()) + 0.5_f32;
                        ui.painter().line_segment(
                            [Pos2::new(hdr_r.left(), hy), Pos2::new(hdr_r.right(), hy)],
                            stroke1(C_N800),
                        );
                        let hdr_title = format!("DETECTED SAVES ({})", self.detected_saves.len());
                        paint_text_vcentered(
                            ui.painter(),
                            hdr_r.left() + 12.0_f32,
                            snap(hdr_r.center().y),
                            Align::Min,
                            hdr_title.as_str(),
                            mono_font(10.0_f32),
                            C_N500,
                        );
                        let res_r = Rect::from_min_size(
                            Pos2::new(hdr_r.right() - 50.0_f32, hdr_r.top() + 2.0_f32),
                            Vec2::new(44.0_f32, 24.0_f32),
                        );
                        let add_r = Rect::from_min_size(
                            Pos2::new(res_r.left() - 56.0_f32, hdr_r.top() + 2.0_f32),
                            Vec2::new(54.0_f32, 24.0_f32),
                        );
                        let res_resp = ui.interact(
                            res_r,
                            Id::new("popup_saves_rescan"),
                            Sense::click(),
                        );
                        let add_resp = ui.interact(
                            add_r,
                            Id::new("popup_saves_add_folder"),
                            Sense::click(),
                        );
                        if res_resp.hovered() || add_resp.hovered() {
                            ctx.set_cursor_icon(CursorIcon::PointingHand);
                        }
                        paint_text_vcentered(
                            ui.painter(),
                            add_r.right() - 4.0_f32,
                            snap(hdr_r.center().y),
                            Align::Max,
                            "+ Folder",
                            mono_font(10.0_f32),
                            if add_resp.hovered() { C_WHITE } else { C_N500 },
                        );
                        paint_text_vcentered(
                            ui.painter(),
                            hdr_r.right() - 12.0_f32,
                            snap(hdr_r.center().y),
                            Align::Max,
                            "Rescan",
                            mono_font(10.0_f32),
                            if res_resp.hovered() { C_WHITE } else { C_N500 },
                        );
                        if add_resp.clicked() {
                            add_folder_clicked = true;
                            keep_open = false;
                        }
                        if res_resp.clicked() {
                            rescan_clicked = true;
                        }

                        if self.detected_saves.is_empty() {
                            Frame::none()
                                .inner_margin(Margin::symmetric(12.0_f32, 12.0_f32))
                                .show(ui, |ui| {
                                    ui.label(
                                        RichText::new(if self.is_discovering_saves {
                                            "Scanning installed launchers…"
                                        } else {
                                            "No launcher saves found. Click + Folder to add a custom or cracked launcher folder."
                                        })
                                        .font(sans_font(11.5_f32))
                                        .color(C_N400),
                                    );
                                });
                        } else {
                            apply_scroll_theme(ui, false);
                            ScrollArea::vertical()
                                .id_salt("detected_saves_scroll")
                                .max_height(320.0_f32)
                                .auto_shrink([false, true])
                                .show(ui, |ui| {
                                    ui.spacing_mut().item_spacing = Vec2::ZERO;
                                    for (idx, item) in self.detected_saves.iter().enumerate() {
                                        let row_h = 46.0_f32;
                                        let (row_r, row_resp) = ui.allocate_exact_size(
                                            Vec2::new(w, row_h),
                                            Sense::click(),
                                        );
                                        if row_resp.hovered() {
                                            ctx.set_cursor_icon(CursorIcon::PointingHand);
                                            ui.painter().rect_filled(row_r, Rounding::ZERO, C_N950);
                                        }
                                        if idx > 0 {
                                            let dy = snap(row_r.top()) + 0.5_f32;
                                            ui.painter().line_segment(
                                                [
                                                    Pos2::new(row_r.left(), dy),
                                                    Pos2::new(row_r.right(), dy),
                                                ],
                                                stroke1(C_N900),
                                            );
                                        }
                                        let text_max = (w - 28.0_f32).max(80.0_f32);
                                        let title_fit = truncate_to_width(
                                            ui.painter(),
                                            item.level_name.as_str(),
                                            &sans_font(12.0_f32),
                                            text_max * 0.62_f32,
                                        );
                                        let (sans_base, sans_cap_mid) = {
                                            let ref_s = ui.painter().layout_no_wrap(
                                                "H".into(),
                                                sans_font(12.0_f32),
                                                C_WHITE,
                                            );
                                            if ref_s.mesh_bounds.height() > 0.0_f32 {
                                                (
                                                    ref_s.mesh_bounds.bottom(),
                                                    ref_s.mesh_bounds.center().y,
                                                )
                                            } else {
                                                (ref_s.size().y, ref_s.size().y * 0.5_f32)
                                            }
                                        };
                                        let folder_base =
                                            font_baseline_offset(ui.painter(), mono_font(10.0_f32));
                                        let title_col =
                                            if row_resp.hovered() { C_WHITE } else { C_N200 };
                                        let sans_g = ui.painter().layout_no_wrap(
                                            title_fit,
                                            sans_font(12.0_f32),
                                            title_col,
                                        );
                                        let title_w = sans_g.size().x;
                                        let row1_top = snap(row_r.top() + 15.0_f32 - sans_cap_mid);
                                        let row1_baseline = row1_top + sans_base;
                                        ui.painter().galley(
                                            Pos2::new(snap(row_r.left() + 12.0_f32), row1_top),
                                            sans_g,
                                            title_col,
                                        );
                                        if !item.folder_name.is_empty() {
                                            let rem_w =
                                                (text_max - title_w - 8.0_f32).max(24.0_f32);
                                            let folder_fit = truncate_to_width(
                                                ui.painter(),
                                                item.folder_name.as_str(),
                                                &mono_font(10.0_f32),
                                                rem_w,
                                            );
                                            let folder_g = ui.painter().layout_no_wrap(
                                                folder_fit,
                                                mono_font(10.0_f32),
                                                C_N500,
                                            );
                                            ui.painter().galley(
                                                Pos2::new(
                                                    snap(
                                                        row_r.left() + 12.0_f32 + title_w + 8.0_f32,
                                                    ),
                                                    snap(row1_baseline - folder_base),
                                                ),
                                                folder_g,
                                                C_N500,
                                            );
                                        }
                                        let sub =
                                            format!("{} · {}", item.mc_version, item.launcher);
                                        let sub_fit = truncate_to_width(
                                            ui.painter(),
                                            sub.as_str(),
                                            &mono_font(10.0_f32),
                                            text_max,
                                        );
                                        paint_text_vcentered(
                                            ui.painter(),
                                            row_r.left() + 12.0_f32,
                                            snap(row_r.top() + 33.0_f32),
                                            Align::Min,
                                            sub_fit.as_str(),
                                            mono_font(10.0_f32),
                                            C_N500,
                                        );
                                        if row_resp.clicked() {
                                            chosen_save = Some(item.path.clone());
                                            keep_open = false;
                                        }
                                    }
                                });
                        }
                    });
            });

        let clicked_outside = ctx.input(|i| {
            i.pointer.primary_clicked()
                && i.pointer
                    .interact_pos()
                    .map_or(false, |pos| !area_resp.response.rect.contains(pos))
        });
        if clicked_outside || ctx.input(|i| i.key_pressed(Key::Escape)) {
            keep_open = false;
        }
        self.saves_menu_open = keep_open;
        if add_folder_clicked {
            self.add_launcher_folder(ctx, now);
        } else if rescan_clicked {
            self.trigger_saves_discovery(ctx);
        } else if let Some(path) = chosen_save {
            self.start_scan_path(path, ctx.clone());
        }
    }
}

impl eframe::App for IndexaApp {
    fn update(&mut self, ctx: &Context, _frame: &mut eframe::Frame) {
        let now = ctx.input(|i| i.time);
        if let Some(initial) = self.pending_initial_path.take() {
            self.start_scan_path(initial, ctx.clone());
        }
        if self.startup_frames < 4 {
            self.startup_frames += 1;
            if self.startup_frames == 3 {
                crate::trim_process_memory();
            } else if self.startup_frames < 3 {
                ctx.request_repaint();
            }
        }
        if let Some(trim_at) = self.idle_trim_at {
            if now >= trim_at {
                self.idle_trim_at = None;
                crate::trim_process_memory();
            } else {
                ctx.request_repaint_after(std::time::Duration::from_millis(300));
            }
        }
        if let Some((_, expires)) = self.notice {
            if now >= expires {
                self.notice = None;
            } else {
                ctx.request_repaint_after(std::time::Duration::from_millis(200));
            }
        }

        if !self.show_proxy
            && ctx.input(|i| {
                (i.modifiers.ctrl || i.modifiers.command)
                    && !i.modifiers.alt
                    && i.key_pressed(Key::F)
            })
        {
            self.recent_menu_open = false;
            self.saves_menu_open = false;
            self.menu = None;
            self.open_dropdown = None;
            self.pending_select_all_search = true;
            ctx.memory_mut(|m| m.request_focus(Id::new("sidebar_search")));
        }

        self.poll_worker(now, ctx);
        self.render_workspace(ctx, now);

        // Drag-and-drop onto native window
        let dropped: Vec<PathBuf> = ctx.input(|i| {
            i.raw
                .dropped_files
                .iter()
                .filter_map(|f| f.path.clone())
                .collect()
        });
        if let Some(path) = dropped.into_iter().next() {
            self.start_scan_path(path, ctx.clone());
        }

        if self.saves_menu_open {
            self.render_saves_dropdown(ctx, now);
        }
        if self.recent_menu_open {
            self.render_recent_dropdown(ctx, now);
        }
        if self.show_proxy {
            self.render_proxy_dialog(ctx);
        }
        if self.menu.is_some() {
            self.render_context_menu(ctx, now);
        }
    }
}
