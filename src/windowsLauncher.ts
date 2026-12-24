export async function downloadWindowsLauncherBat(): Promise<'saved' | 'cancelled'> {
  const res = await fetch('./build_indexa_tauri.bat', { cache: 'no-store' });
  if (!res.ok) {
    throw new Error(`Launcher script unavailable (${res.status}). Run scripts/sync_launcher_tauri.py to regenerate.`);
  }
  const content = await res.text();
  const blob = new Blob([content], { type: 'application/octet-stream' });

  const win = window as unknown as {
    showSaveFilePicker?: (options?: {
      suggestedName?: string;
      types?: Array<{ description?: string; accept: Record<string, string[]> }>;
    }) => Promise<{
      createWritable: () => Promise<{ write: (data: Blob) => Promise<void>; close: () => Promise<void> }>;
    }>;
  };
  if (typeof win.showSaveFilePicker === 'function') {
    try {
      const handle = await win.showSaveFilePicker({
        suggestedName: 'build_indexa_tauri.bat',
        types: [{ description: 'Windows Batch Launcher', accept: { 'application/octet-stream': ['.bat'] } }],
      });
      const writable = await handle.createWritable();
      await writable.write(blob);
      await writable.close();
      return 'saved';
    } catch (error) {
      if (error instanceof DOMException && error.name === 'AbortError') {
        return 'cancelled';
      }
    }
  }
  const url = URL.createObjectURL(blob);
  const link = document.createElement('a');
  link.href = url;
  link.download = 'build_indexa_tauri.bat';
  document.body.appendChild(link);
  link.click();
  document.body.removeChild(link);
  window.setTimeout(() => URL.revokeObjectURL(url), 1000);
  return 'saved';
}
