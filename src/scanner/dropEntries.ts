import type { SaveFileEntry } from '../types';

export type DroppedSavePayload =
  | { kind: 'zip'; file: File }
  | { kind: 'entries'; entries: SaveFileEntry[]; folderName?: string }
  | { kind: 'files'; files: File[] };

interface WebkitEntryLike {
  isFile: boolean;
  isDirectory: boolean;
  name: string;
  fullPath: string;
  file?: (success: (file: File) => void, error?: (err: unknown) => void) => void;
  createReader?: () => {
    readEntries: (
      success: (entries: WebkitEntryLike[]) => void,
      error?: (err: unknown) => void
    ) => void;
  };
}

function getAsEntry(item: DataTransferItem): WebkitEntryLike | null {
  try {
    const fn = (item as unknown as { webkitGetAsEntry?: () => unknown }).webkitGetAsEntry;
    return typeof fn === 'function' ? (fn.call(item) as WebkitEntryLike | null) : null;
  } catch {
    return null;
  }
}

function readFileFromEntry(entry: WebkitEntryLike): Promise<File | null> {
  return new Promise((resolve) => {
    if (!entry.file) {
      resolve(null);
      return;
    }
    entry.file(
      (file) => resolve(file),
      () => resolve(null)
    );
  });
}

function readDirectoryBatch(
  reader: NonNullable<WebkitEntryLike['createReader']> extends () => infer R ? R : never
): Promise<WebkitEntryLike[]> {
  return new Promise((resolve) => {
    reader.readEntries(
      (batch) => resolve(batch),
      () => resolve([])
    );
  });
}

async function collectEntryFiles(
  entry: WebkitEntryLike,
  out: SaveFileEntry[]
): Promise<void> {
  if (entry.isFile) {
    const file = await readFileFromEntry(entry);
    if (!file) return;
    const relPath = entry.fullPath.replace(/^\/+/, '') || file.name;
    out.push({
      path: relPath,
      size: file.size,
      readBytes: async () => new Uint8Array(await file.arrayBuffer()),
    });
    return;
  }
  if (entry.isDirectory && entry.createReader) {
    const reader = entry.createReader();
    while (true) {
      const batch = await readDirectoryBatch(reader);
      if (!batch || batch.length === 0) break;
      for (const child of batch) {
        await collectEntryFiles(child, out);
      }
    }
  }
}

export function inferFolderNameFromEntries(entries: SaveFileEntry[]): string | undefined {
  const firstWithSlash = entries.find((e) => e.path.includes('/'));
  if (!firstWithSlash) return undefined;
  const top = firstWithSlash.path.split('/')[0]?.trim();
  return top || undefined;
}

export function captureDataTransferResolver(
  dataTransfer: DataTransfer
): () => Promise<DroppedSavePayload | null> {
  // DataTransferItem.webkitGetAsEntry() and FileList must be captured synchronously inside onDrop.
  const rawFiles = Array.from(dataTransfer.files ?? []);
  const rawItems = Array.from(dataTransfer.items ?? []);
  const entries = rawItems
    .map(getAsEntry)
    .filter((entry): entry is WebkitEntryLike => Boolean(entry));

  return async () => {
    if (entries.length > 0) {
      if (entries.length === 1 && entries[0].isFile && /\.zip$/i.test(entries[0].name)) {
        const file = await readFileFromEntry(entries[0]);
        if (file) return { kind: 'zip', file };
      }

      const collected: SaveFileEntry[] = [];
      for (const rootEntry of entries) {
        await collectEntryFiles(rootEntry, collected);
      }
      if (collected.length > 0) {
        if (collected.length === 1 && /\.zip$/i.test(collected[0].path) && rawFiles[0]) {
          return { kind: 'zip', file: rawFiles[0] };
        }
        const rootDir = entries.find((e) => e.isDirectory)?.name;
        return {
          kind: 'entries',
          entries: collected,
          folderName: rootDir || inferFolderNameFromEntries(collected),
        };
      }
    }

    if (rawFiles.length === 0) return null;
    if (rawFiles.length === 1 && /\.zip$/i.test(rawFiles[0].name)) {
      return { kind: 'zip', file: rawFiles[0] };
    }
    return { kind: 'files', files: rawFiles };
  };
}
