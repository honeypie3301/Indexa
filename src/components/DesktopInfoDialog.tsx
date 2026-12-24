import { useState } from 'react';
import { Download, X } from 'lucide-react';
import { downloadWindowsLauncherBat } from '../windowsLauncher';

interface DesktopInfoDialogProps {
  onOpenWebApp: () => void;
  onClose: () => void;
}

export function DesktopInfoDialog({ onOpenWebApp, onClose }: DesktopInfoDialogProps) {
  const [status, setStatus] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  const handleDownloadBat = async () => {
    setBusy(true);
    setStatus(null);
    try {
      const outcome = await downloadWindowsLauncherBat();
      setStatus(
        outcome === 'saved'
          ? 'Saved build_indexa.bat. Double-click it anywhere on Windows to build Indexa.exe.'
          : null
      );
    } catch (err) {
      setStatus(err instanceof Error ? err.message : 'Unable to download launcher script.');
    } finally {
      setBusy(false);
    }
  };

  return (
    <div
      className="fixed inset-0 z-50 bg-black/80 flex items-center justify-center p-4"
      onClick={onClose}
      role="dialog"
      aria-modal="true"
      aria-label="Desktop EXE Builder"
    >
      <div
        className="w-full max-w-lg border border-neutral-700 bg-black text-white"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="px-4 py-3 border-b border-neutral-800 flex items-center justify-between gap-3">
          <h2 className="text-sm font-medium text-white">Windows Desktop App (Indexa.exe)</h2>
          <button
            type="button"
            onClick={onClose}
            aria-label="Close dialog"
            className="p-1 text-neutral-400 hover:text-white cursor-pointer"
          >
            <X className="w-4 h-4" strokeWidth={1.6} />
          </button>
        </div>
        <div className="p-4 space-y-3 text-xs leading-relaxed text-neutral-300">
          <p>
            Download <code className="font-mono text-neutral-100">build_indexa.bat</code> — a standalone, self-contained Windows builder modeled on Quota. It embeds the full Rust source tree and sharp monochrome <code className="font-mono text-neutral-100">I</code> icons (<code className="font-mono text-neutral-100">PerMonitorV2</code> DPI manifest + classic BMP/PNG <code className="font-mono text-neutral-100">.ico</code>), installs Rust/MSVC tools if needed, and outputs native <code className="font-mono text-neutral-100">Indexa.exe</code> into your Downloads folder.
          </p>
          <p>
            Runs natively via <code className="font-mono text-neutral-100">eframe</code>/<code className="font-mono text-neutral-100">egui</code> with zero Microsoft Edge or WebView2 processes — Task Manager shows <code className="font-mono text-neutral-100">Indexa.exe</code> directly.
          </p>
          <pre className="border border-neutral-800 bg-neutral-950 p-2.5 font-mono text-[11px] text-neutral-200 overflow-x-auto">
            python3 scripts/sync_launcher.py   # refresh .bat after edits
          </pre>
          {status ? <p className="font-mono text-[11px] text-neutral-200">{status}</p> : null}
          <div className="pt-2 border-t border-neutral-900 flex flex-wrap items-center justify-end gap-2">
            <button
              type="button"
              disabled={busy}
              onClick={() => void handleDownloadBat()}
              className="h-8 px-3 border border-white bg-white text-black text-xs font-medium hover:bg-neutral-200 disabled:opacity-40 transition-colors inline-flex items-center gap-1.5 cursor-pointer"
            >
              <Download className="w-3.5 h-3.5" strokeWidth={1.6} />
              <span>Download build_indexa.bat</span>
            </button>
            <button
              type="button"
              onClick={() => {
                onClose();
                onOpenWebApp();
              }}
              className="h-8 px-3 border border-neutral-700 bg-black text-xs text-white hover:bg-white hover:text-black transition-colors cursor-pointer"
            >
              Open Web App
            </button>
          </div>
        </div>
      </div>
    </div>
  );
}
