import { isDesktopApp, isTauriApp, pickNativeSaveFolder, tauriPickAndScan } from './desktopBridge';
import { createDemoSaveEntries } from './scanner/demoWorld';
import { entriesFromZipBytes, runTwoStageSaveScan } from './scanner/engine';
import type { SaveFileEntry, ScanProgressEvent, ScanResult } from './types';

export interface ScannerBridgeOptions {
  folderName?: string;
  onProgress?: (event: ScanProgressEvent) => void;
  onPartialResult?: (result: ScanResult) => void;
  signal?: AbortSignal;
}

export function isDesktopBridge(): boolean {
  return isDesktopApp();
}

export async function pickAndScanNativeSave(
  options: ScannerBridgeOptions = {}
): Promise<{ cancelled: boolean; result?: ScanResult }> {
  if (isTauriApp()) {
    return tauriPickAndScan('folder', options.onProgress);
  }
  const picked = await pickNativeSaveFolder();
  if (picked.cancelled) {
    return { cancelled: true };
  }
  const folderName = picked.rootDir.split(/[\\/]/).filter(Boolean).pop();
  const result = await scanSaveEntries(picked.entries, { ...options, folderName });
  return { cancelled: false, result };
}

export async function pickAndScanNativeZip(
  options: ScannerBridgeOptions = {}
): Promise<{ cancelled: boolean; result?: ScanResult }> {
  return tauriPickAndScan('zip', options.onProgress);
}

export async function pickAndScanNativeSims3(
  options: ScannerBridgeOptions = {}
): Promise<{ cancelled: boolean; result?: ScanResult }> {
  return tauriPickAndScan('sims3-folder', options.onProgress);
}

export async function scanSaveEntries(
  entries: SaveFileEntry[],
  options: ScannerBridgeOptions = {}
): Promise<ScanResult> {
  return runTwoStageSaveScan(entries, {
    folderName: options.folderName,
    onProgress: options.onProgress,
    onPartialResult: options.onPartialResult,
    signal: options.signal,
  });
}

export async function scanZipFile(
  file: File,
  options: ScannerBridgeOptions = {}
): Promise<ScanResult> {
  const buf = new Uint8Array(await file.arrayBuffer());
  const entries = entriesFromZipBytes(buf);
  const folderName = file.name.replace(/\.zip$/i, '').trim() || undefined;
  return scanSaveEntries(entries, { ...options, folderName });
}

export async function scanFileList(
  files: FileList | File[],
  options: ScannerBridgeOptions = {}
): Promise<ScanResult> {
  const arr = Array.from(files);
  if (arr.length === 1 && /\.zip$/i.test(arr[0].name)) {
    return scanZipFile(arr[0], options);
  }
  const entries: SaveFileEntry[] = arr.map((f) => ({
    path: (f as File & { webkitRelativePath?: string }).webkitRelativePath || f.name,
    size: f.size,
    readBytes: async () => new Uint8Array(await f.arrayBuffer()),
  }));
  return scanSaveEntries(entries, options);
}

export async function scanDemoWorld(
  options: ScannerBridgeOptions = {}
): Promise<ScanResult> {
  const entries = createDemoSaveEntries();
  return scanSaveEntries(entries, { ...options, folderName: 'eldergrove-survival' });
}
