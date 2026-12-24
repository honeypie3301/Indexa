# Indexa

Recover exact mod lists from modded Minecraft Java Edition (1.13+) save folders and `.zip` archives.

Indexa is built for players who accidentally deleted their `mods/` folder, lost a modpack, moved to a new launcher or PC, or downloaded a world without knowing which mods it needs. It scans the save itself—from `level.dat` down into chests, barrels, shulkers, backpacks, machines, biomes, structures, entities, and custom dimensions—and links each detected mod directly to **Modrinth** and **CurseForge**.

## What It Scans

- **Instant metadata pass:** `level.dat` (including `fml.LoadingModList` with exact versions on NeoForge/Forge), `datapacks/`, `advancements/*.json`, `stats/*.json`, `playerdata/*.dat` (skipping `*_old`), `data/*.dat` (including backpack/QIO/loot caches), `serverconfig/`, `defaultconfigs/`, and custom `dimensions/`. Huge binary caches such as `DistantHorizons.sqlite` are detected by filename only and never read blindly.
- **Strict deep `.mca` NBT scan:** Scans Overworld (`region/`, `entities/`, `poi/`), Nether (`DIM-1/`), End (`DIM1/`), and modded dimensions using strict big-endian NBT parsing (skipping packed `block_states` long arrays so zero raw-byte garbage false positives occur). Catches placed blocks, biomes, structures, scheduled ticks, villager trades, POIs, entities, 1.20.5+ data components, and items nested inside chests, barrels, shulkers, backpacks, and machines.
- **Active vs. historical separation:** Splits `active` loaded mods from `historical_removed` traces still baked into chunks/chests/loot history, automatically surfaces `required_dependency` libraries from Modrinth/CurseForge, and flags optional client-only mods (such as Sodium or Iris).
- **Direct mod links:** Resolves detected namespaces to **Modrinth** (public API v2, no key required) and **CurseForge** (via an optional configurable proxy URL) with confidence scoring, alias deduplication, backoff, and caching.

## Supported Versions & Loaders

- **Minecraft:** Java Edition **1.13+** (string `ResourceLocation` identifiers)
- **Loaders:** **NeoForge**, **Forge**, **Fabric**, **Quilt**, and **Vanilla + datapacks**
- **Inputs:** Save folder upload, drag-and-drop directory, `.zip` archive, or the built-in synthetic Demo World

## Architecture

- **Frontend (`src/`):** React, TypeScript, Vite, and Tailwind CSS with sharp monochrome UI controls, a typed scanner bridge (`src/scannerBridge.ts`), a pure-TypeScript binary NBT/MCA engine (`src/scanner/`), and a rate-limited mod resolver (`src/modResolver.ts`).
- **Companion Rust Scanner (`scanner-rs/`):** Native parallel CLI sidecar built with `fastnbt`, `rayon`, `flate2`, `serde_json`, `walkdir`, and `zip` that emits JSONL progress and result events for multi-GB saves.

## Setup & Local Development

```bash
npm install
npm run dev
```

Build the production site:

```bash
npm run build
```

Run the scanner and resolver unit tests:

```bash
npx --yes tsx --test src/scanner/scanner.test.ts
```

### Building the Rust Scanner Sidecar (Optional)

```bash
cargo build --release --manifest-path scanner-rs/Cargo.toml
./scanner-rs/target/release/indexa-engine /path/to/world
```

### Optional CurseForge Proxy URL

Because CurseForge requires an API key, no key is embedded in client code. To enable CurseForge links alongside Modrinth, click **Proxy** in the workspace header and enter the base URL of a proxy service implementing:

```text
GET {proxyUrl}/mods/search?gameId=432&classId=6&gameVersion=<mcVersion>&modLoaderType=<loaderEnum>&searchFilter=<term>&pageSize=5
```

If left empty or unreachable, CurseForge is skipped gracefully and Modrinth resolution continues normally.

## GitHub Pages Deployment

The web app uses hash routing (`#/` and `#/app`) and relative Vite assets (`base: process.env.VITE_BASE_PATH || './'`). A pre-configured workflow is included at `.github/workflows/deploy.yml`.

1. Push this repository to GitHub with default branch `main`.
2. Open **Settings → Pages**.
3. Set **Source** to **GitHub Actions**.
4. Trigger a push to `main` (or run the workflow manually from the **Actions** tab).

## Limitations & Notes

- Legacy **1.7.10–1.12.2** numeric block/item IDs are out of scope.
- Pure library, performance, or recipe-only mods may leave no traces inside Fabric/Quilt saves where `fml.LoadingModList` is absent (required dependencies are hydrated from Modrinth/CurseForge automatically where possible).
- Internal namespaces do not always match Modrinth or CurseForge slugs; known aliases (for example `nova_structures` → `mr_dungeons_andtaverns`), normalized fuzzy search, download tie-breaking, and confidence scoring mitigate mismatches.
