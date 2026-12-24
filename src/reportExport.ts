import type { ResolvedMod, ScanMetadata } from './types';

function sanitizeFilename(name: string): string {
  return name.trim().replace(/[<>:"/\\|?*\x00-\x1f]+/g, '-').replace(/\s+/g, '-') || 'indexa-report';
}

export function defaultReportBase(metadata: ScanMetadata): string {
  const raw = metadata.folderName?.trim() || metadata.levelName;
  const slug = raw
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '');
  return slug ? `${slug}-mods` : 'indexa-mods';
}

export function buildMarkdownReport(metadata: ScanMetadata, mods: ResolvedMod[]): string {
  const lines: string[] = [
    `# ${metadata.levelName}${metadata.folderName ? ` (${metadata.folderName})` : ''} — Mod Scan Report`,
    '',
    ...(metadata.folderName ? [`- **Folder:** \`${metadata.folderName}\``] : []),
    `- **Minecraft Version:** ${metadata.mcVersion} (DataVersion ${metadata.dataVersion})`,
    `- **Loader:** ${metadata.loader}`,
    `- **Dimensions:** ${metadata.dimensions.join(', ')}`,
    `- **Chunks Scanned:** ${metadata.totalChunksScanned}`,
    `- **Block Entities Scanned:** ${metadata.totalBlockEntitiesScanned}`,
    `- **Total Mods Indexed:** ${mods.length}`,
    '',
    '| Mod | ID | Version | Bucket | Environment | Hits | Links |',
    '| --- | --- | --- | --- | --- | ---: | --- |',
  ];

  for (const mod of mods) {
    const links: string[] = [];
    if (mod.modrinth) links.push(`[Modrinth](${mod.modrinth.url})`);
    if (mod.curseforge) links.push(`[CurseForge](${mod.curseforge.url})`);
    lines.push(
      `| ${mod.displayName} | \`${mod.id}\` | ${mod.detectedVersion ?? '—'} | ${mod.bucket} | ${mod.environment} | ${mod.totalHits} | ${links.join(' · ') || '—'} |`
    );
  }

  lines.push('');
  return lines.join('\n');
}

export function buildJsonReport(metadata: ScanMetadata, mods: ResolvedMod[]): string {
  return JSON.stringify({ metadata, mods }, null, 2);
}

export function buildCsvReport(mods: ResolvedMod[]): string {
  const esc = (v: string | number | undefined) => {
    const s = String(v ?? '');
    return /[",\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s;
  };
  const header = ['id', 'display_name', 'version', 'bucket', 'environment', 'hits', 'modrinth_url', 'curseforge_url'];
  const rows = mods.map((m) =>
    [
      m.id,
      m.displayName,
      m.detectedVersion ?? '',
      m.bucket,
      m.environment,
      m.totalHits,
      m.modrinth?.url ?? '',
      m.curseforge?.url ?? '',
    ]
      .map(esc)
      .join(',')
  );
  return [header.join(','), ...rows].join('\n');
}

export function downloadTextFile(content: string, filename: string, mimeType: string): void {
  const blob = new Blob([content], { type: mimeType });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = sanitizeFilename(filename);
  document.body.appendChild(a);
  a.click();
  a.remove();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
}
