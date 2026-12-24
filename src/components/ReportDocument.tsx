import { ExternalLink } from 'lucide-react';
import type { ModBucket, ResolvedMod, ScanMetadata } from '../types';

export type PreviewTone = 'paper' | 'dark';
export type PageSize = 'letter' | 'a4';

interface ReportDocumentProps {
  metadata: ScanMetadata;
  mods: ResolvedMod[];
  tone: PreviewTone;
  pageSize: PageSize;
  focusedModId?: string | null;
  isPrintTarget?: boolean;
}

const BUCKET_META: Record<
  ModBucket,
  {
    label: string;
    partLabel: string;
    paperHeader: string;
    paperAccent: string;
  }
> = {
  active: {
    label: 'Active',
    partLabel: 'ACTIVE MODS',
    paperHeader: 'border-b border-emerald-200 bg-emerald-50/80',
    paperAccent: 'text-emerald-700',
  },
  required_dependency: {
    label: 'Required Dependency',
    partLabel: 'REQUIRED DEPENDENCIES',
    paperHeader: 'border-b border-blue-200 bg-blue-50/80',
    paperAccent: 'text-blue-700',
  },
  historical_removed: {
    label: 'Removed Trace',
    partLabel: 'HISTORICAL / REMOVED TRACES',
    paperHeader: 'border-b border-amber-200 bg-amber-50/80',
    paperAccent: 'text-amber-800',
  },
  unresolved: {
    label: 'Unresolved',
    partLabel: 'UNRESOLVED NAMESPACES',
    paperHeader: 'border-b border-neutral-300 bg-neutral-100',
    paperAccent: 'text-neutral-700',
  },
};

const BUCKET_ORDER: ModBucket[] = [
  'active',
  'required_dependency',
  'historical_removed',
  'unresolved',
];

const SOURCE_LABELS: Record<string, string> = {
  level_dat_modlist: 'level.dat mod list',
  level_dat_datapacks: 'level.dat datapacks',
  level_dat_worldgen: 'level.dat worldgen',
  level_dat_gamerules: 'level.dat gamerules',
  datapacks_folder: 'datapacks/',
  advancements: 'advancements/',
  stats: 'stats/',
  playerdata: 'playerdata/',
  global_data_dat: 'data/*.dat',
  serverconfig: 'serverconfig/',
  dimension_folder: 'dimensions/',
  sibling_mod_folder: 'save folder',
  region_block_palette: 'block palette',
  region_biome_palette: 'biome palette',
  region_structure: 'structures',
  region_tick: 'scheduled ticks',
  block_entity_container: 'container NBT',
  block_entity_component: 'data components',
  entity_data: 'entities/',
  poi_data: 'poi/',
};

export function ReportDocument({
  metadata,
  mods,
  tone,
  pageSize,
  focusedModId = null,
  isPrintTarget = false,
}: ReportDocumentProps) {
  const isPaper = tone === 'paper';
  const widthClass = isPrintTarget
    ? 'max-w-none'
    : isPaper
      ? pageSize === 'a4'
        ? 'max-w-[794px]'
        : 'max-w-[816px]'
      : 'max-w-[880px]';

  const sheetClass = isPaper
    ? isPrintTarget
      ? 'bg-white text-neutral-950 p-0'
      : 'bg-white text-neutral-950 border border-neutral-300 shadow-[0_0_0_1px_rgba(255,255,255,0.08)] p-6 sm:p-10'
    : 'bg-black text-neutral-200 px-4 py-6 sm:px-6';

  const grouped = BUCKET_ORDER.map((bucket) => ({
    bucket,
    items: mods.filter((m) => m.bucket === bucket),
  })).filter((g) => g.items.length > 0);

  let cardIndex = 0;

  return (
    <article
      className={`mx-auto w-full ${widthClass} ${sheetClass}`}
      aria-label={`${metadata.levelName} mod scan report`}
    >
      <header
        className={`pb-4 mb-5 border-b ${
          isPaper ? 'border-neutral-300' : 'border-neutral-800'
        }`}
      >
        <h1
          className={`font-semibold tracking-[-0.015em] leading-tight [text-wrap:balance] ${
            isPaper
              ? 'text-[22px] sm:text-[24px] text-neutral-950'
              : 'text-[20px] sm:text-[22px] text-white'
          }`}
        >
          {metadata.levelName}
        </h1>
        <div
          className={`mt-2.5 flex flex-col gap-1 text-[11px] leading-[1.45] ${
            isPaper ? 'text-neutral-600' : 'text-neutral-500'
          }`}
        >
          <div className="flex flex-wrap items-baseline gap-x-4 gap-y-1">
            <span>
              <strong className={isPaper ? 'font-semibold text-neutral-800' : 'text-neutral-300'}>
                Version
              </strong>{' '}
              <span className="font-mono tabular-nums">{metadata.mcVersion}</span>
            </span>
            <span>
              <strong className={isPaper ? 'font-semibold text-neutral-800' : 'text-neutral-300'}>
                Loader
              </strong>{' '}
              <span className="font-mono">{metadata.loader}</span>
            </span>
            <span>
              <strong className={isPaper ? 'font-semibold text-neutral-800' : 'text-neutral-300'}>
                DataVersion
              </strong>{' '}
              <span className="font-mono tabular-nums">{metadata.dataVersion || '—'}</span>
            </span>
            <span>
              <strong className={isPaper ? 'font-semibold text-neutral-800' : 'text-neutral-300'}>
                Mods
              </strong>{' '}
              <span className="font-mono tabular-nums">{mods.length}</span>
            </span>
          </div>
          <div className="flex flex-wrap items-baseline gap-x-4 gap-y-1">
            <span>
              <strong className={isPaper ? 'font-semibold text-neutral-800' : 'text-neutral-300'}>
                Dimensions
              </strong>{' '}
              <span className="font-mono">{metadata.dimensions.join(', ')}</span>
            </span>
            <span>
              <strong className={isPaper ? 'font-semibold text-neutral-800' : 'text-neutral-300'}>
                Chunks
              </strong>{' '}
              <span className="font-mono tabular-nums">{metadata.totalChunksScanned}</span>
            </span>
            <span>
              <strong className={isPaper ? 'font-semibold text-neutral-800' : 'text-neutral-300'}>
                Block Entities
              </strong>{' '}
              <span className="font-mono tabular-nums">{metadata.totalBlockEntitiesScanned}</span>
            </span>
          </div>
          {(metadata.skippedBinaryCaches?.length || metadata.siblingFolders?.length) ? (
            <div className="flex flex-wrap items-baseline gap-x-4 gap-y-1">
              {metadata.siblingFolders && metadata.siblingFolders.length > 0 ? (
                <span>
                  <strong className={isPaper ? 'font-semibold text-neutral-800' : 'text-neutral-300'}>
                    Sibling folders
                  </strong>{' '}
                  <span className="font-mono">{metadata.siblingFolders.join(', ')}</span>
                </span>
              ) : null}
              {metadata.skippedBinaryCaches && metadata.skippedBinaryCaches.length > 0 ? (
                <span>
                  <strong className={isPaper ? 'font-semibold text-neutral-800' : 'text-neutral-300'}>
                    Caches detected (skipped)
                  </strong>{' '}
                  <span className="font-mono">{metadata.skippedBinaryCaches.join(', ')}</span>
                </span>
              ) : null}
            </div>
          ) : null}
        </div>
      </header>

      {grouped.length === 0 ? (
        <p className={`text-[13px] ${isPaper ? 'text-neutral-600' : 'text-neutral-400'}`}>
          No mods match the current filter.
        </p>
      ) : (
        <div className="space-y-4">
          {grouped.map((group) => {
            const meta = BUCKET_META[group.bucket];
            return (
              <section key={group.bucket} id={`section-${group.bucket}`} className="scroll-mt-4">
                <div className="my-4 flex items-center gap-3 select-none">
                  <div
                    className={`h-px flex-1 border-t border-dashed ${
                      isPaper ? 'border-neutral-300' : 'border-neutral-800'
                    }`}
                  />
                  <span
                    className={`font-mono text-[10.5px] uppercase tracking-[0.08em] ${
                      isPaper ? 'text-neutral-500' : 'text-neutral-500'
                    }`}
                  >
                    {meta.partLabel} ({group.items.length})
                  </span>
                  <div
                    className={`h-px flex-1 border-t border-dashed ${
                      isPaper ? 'border-neutral-300' : 'border-neutral-800'
                    }`}
                  />
                </div>

                <div className="space-y-3.5">
                  {group.items.map((mod) => {
                    cardIndex += 1;
                    const isFocused = focusedModId === mod.id;
                    const allowBreak = mod.evidence.length > 4;
                    return (
                      <section
                        key={mod.id}
                        id={`mod-card-${mod.id}`}
                        className={`cv-card print-card ${allowBreak ? 'print-allow-break' : ''} scroll-mt-4 border ${
                          isPaper
                            ? isFocused
                              ? 'border-neutral-950 bg-white'
                              : 'border-neutral-300 bg-white'
                            : isFocused
                              ? 'border-white bg-black'
                              : 'border-neutral-800 bg-black'
                        }`}
                      >
                        <div
                          className={`flex flex-wrap items-center justify-between gap-2 ${
                            isPaper
                              ? `px-3 py-1.5 ${meta.paperHeader}`
                              : 'px-3.5 py-2 border-b border-neutral-800 bg-neutral-950'
                          }`}
                        >
                          <div className="flex flex-wrap items-baseline gap-x-2 gap-y-0.5 min-w-0">
                            <span
                              className={`tabular-nums ${
                                isPaper
                                  ? `text-[11px] font-semibold ${meta.paperAccent}`
                                  : 'text-[11px] font-mono font-medium uppercase tracking-[0.08em] text-neutral-200'
                              }`}
                            >
                              #{cardIndex} · {mod.displayName}
                            </span>
                            <span
                              className={`font-mono text-[10.5px] ${
                                isPaper ? 'text-neutral-600' : 'text-neutral-500'
                              }`}
                            >
                              {mod.id}
                              {mod.detectedVersion ? `@${mod.detectedVersion}` : ''}
                            </span>
                            {mod.environment === 'client' ? (
                              <span
                                className={`font-mono text-[10px] ${
                                  isPaper ? 'text-amber-800' : 'text-neutral-400'
                                }`}
                              >
                                client-only optional
                              </span>
                            ) : null}
                          </div>
                          <span
                            className={`font-mono text-[10.5px] tabular-nums shrink-0 ${
                              isPaper ? 'text-neutral-600' : 'text-neutral-500'
                            }`}
                          >
                            {meta.label} · {mod.totalHits} {mod.totalHits === 1 ? 'hit' : 'hits'}
                          </span>
                        </div>

                        <div className={isPaper ? 'px-3.5 py-2.5 space-y-2.5' : 'px-4 py-3 space-y-3'}>
                          {(mod.modrinth?.summary || mod.curseforge?.summary) ? (
                            <p
                              className={`text-[13px] leading-[1.55] ${
                                isPaper ? 'text-neutral-900' : 'text-neutral-200'
                              }`}
                            >
                              {mod.modrinth?.summary ?? mod.curseforge?.summary}
                            </p>
                          ) : null}

                          <div className="flex flex-wrap items-center gap-x-4 gap-y-1.5 text-[12px]">
                            {mod.modrinth ? (
                              <a
                                href={mod.modrinth.url}
                                target="_blank"
                                rel="noopener noreferrer"
                                className={`inline-flex items-center gap-1 underline underline-offset-2 ${
                                  isPaper
                                    ? 'text-blue-700 hover:text-blue-900'
                                    : 'text-white hover:text-neutral-300'
                                }`}
                              >
                                <span>Modrinth</span>
                                <ExternalLink className="w-3 h-3" strokeWidth={1.6} />
                              </a>
                            ) : null}
                            {mod.curseforge ? (
                              <a
                                href={mod.curseforge.url}
                                target="_blank"
                                rel="noopener noreferrer"
                                className={`inline-flex items-center gap-1 underline underline-offset-2 ${
                                  isPaper
                                    ? 'text-blue-700 hover:text-blue-900'
                                    : 'text-white hover:text-neutral-300'
                                }`}
                              >
                                <span>CurseForge</span>
                                <ExternalLink className="w-3 h-3" strokeWidth={1.6} />
                              </a>
                            ) : null}
                            {!mod.modrinth && !mod.curseforge ? (
                              <span
                                className={`font-mono text-[11px] ${
                                  isPaper ? 'text-neutral-500' : 'text-neutral-500'
                                }`}
                              >
                                No external page resolved yet
                              </span>
                            ) : null}
                            {(mod.modrinth || mod.curseforge) ? (
                              <span
                                className={`font-mono text-[10.5px] ${
                                  isPaper ? 'text-neutral-500' : 'text-neutral-500'
                                }`}
                              >
                                match: {(mod.modrinth ?? mod.curseforge)?.matchConfidence}
                                {(mod.modrinth ?? mod.curseforge)?.downloads
                                  ? ` · ${((mod.modrinth ?? mod.curseforge)?.downloads ?? 0).toLocaleString()} downloads`
                                  : ''}
                              </span>
                            ) : null}
                          </div>

                          {mod.evidence.length > 0 ? (
                            <div className="overflow-x-auto max-w-full min-w-0">
                              <table
                                className={`w-full border-collapse text-[12px] border ${
                                  isPaper ? 'border-neutral-300' : 'border-neutral-800'
                                }`}
                              >
                                <thead>
                                  <tr className={isPaper ? 'bg-neutral-100' : 'bg-neutral-950'}>
                                    <th
                                      className={`border px-2.5 py-1.5 text-left font-semibold ${
                                        isPaper ? 'border-neutral-300 text-neutral-900' : 'border-neutral-800 text-neutral-200'
                                      }`}
                                    >
                                      Source
                                    </th>
                                    <th
                                      className={`border px-2.5 py-1.5 text-left font-semibold ${
                                        isPaper ? 'border-neutral-300 text-neutral-900' : 'border-neutral-800 text-neutral-200'
                                      }`}
                                    >
                                      Location
                                    </th>
                                    <th
                                      className={`border px-2.5 py-1.5 text-right font-semibold tabular-nums ${
                                        isPaper ? 'border-neutral-300 text-neutral-900' : 'border-neutral-800 text-neutral-200'
                                      }`}
                                    >
                                      Hits
                                    </th>
                                    <th
                                      className={`border px-2.5 py-1.5 text-left font-semibold ${
                                        isPaper ? 'border-neutral-300 text-neutral-900' : 'border-neutral-800 text-neutral-200'
                                      }`}
                                    >
                                      Samples
                                    </th>
                                  </tr>
                                </thead>
                                <tbody>
                                  {mod.evidence.map((ev, eIdx) => (
                                    <tr
                                      key={`${ev.source}-${ev.location}-${eIdx}`}
                                      className={
                                        isPaper
                                          ? eIdx % 2 === 1
                                            ? 'bg-neutral-50/70'
                                            : 'bg-white'
                                          : 'bg-black'
                                      }
                                    >
                                      <td
                                        className={`border px-2.5 py-1.5 align-top whitespace-nowrap ${
                                          isPaper ? 'border-neutral-300 text-neutral-800' : 'border-neutral-800 text-neutral-300'
                                        }`}
                                      >
                                        {SOURCE_LABELS[ev.source] ?? ev.source}
                                      </td>
                                      <td
                                        className={`border px-2.5 py-1.5 align-top font-mono text-[11px] break-words ${
                                          isPaper ? 'border-neutral-300 text-neutral-700' : 'border-neutral-800 text-neutral-400'
                                        }`}
                                      >
                                        {ev.location}
                                      </td>
                                      <td
                                        className={`border px-2.5 py-1.5 align-top text-right font-mono text-[11px] tabular-nums ${
                                          isPaper ? 'border-neutral-300 text-neutral-800' : 'border-neutral-800 text-neutral-300'
                                        }`}
                                      >
                                        {ev.hitCount}
                                      </td>
                                      <td
                                        className={`border px-2.5 py-1.5 align-top font-mono text-[10.5px] break-words ${
                                          isPaper ? 'border-neutral-300 text-neutral-700' : 'border-neutral-800 text-neutral-300'
                                        }`}
                                      >
                                        {ev.samples.join(', ')}
                                      </td>
                                    </tr>
                                  ))}
                                </tbody>
                              </table>
                            </div>
                          ) : null}
                        </div>
                      </section>
                    );
                  })}
                </div>
              </section>
            );
          })}
        </div>
      )}
    </article>
  );
}
