import { useState } from 'react';
import { X } from 'lucide-react';
import { isTauriApp } from '../desktopBridge';
import { clearResolverCache, getResolverCacheStats, normalizeCurseForgeInput } from '../modResolver';

interface ProxyDialogProps {
  proxyUrl: string;
  onSave: (url: string) => void;
  onReResolve: () => void;
  hasScan: boolean;
  onClose: () => void;
}

function formatCacheStats(): string {
  const { entries, bytes } = getResolverCacheStats();
  if (entries === 0) return 'Lookup cache: empty';
  const kb = bytes >= 1024 ? `${(bytes / 1024).toFixed(1)} KB` : `${bytes} B`;
  return `Lookup cache: ${entries} mods (${kb})`;
}

export function ProxyDialog({
  proxyUrl,
  onSave,
  onReResolve,
  hasScan,
  onClose,
}: ProxyDialogProps) {
  const [draft, setDraft] = useState(proxyUrl);
  const [cacheNotice, setCacheNotice] = useState<string>(formatCacheStats);
  const cfMode = normalizeCurseForgeInput(draft).mode;
  const webRawKeyWarning = !isTauriApp() && cfMode === 'apikey';

  return (
    <div
      className="fixed inset-0 z-50 bg-black/80 flex items-center justify-center p-4"
      onClick={onClose}
      role="dialog"
      aria-modal="true"
      aria-label="CurseForge Proxy Settings"
    >
      <div
        className="w-full max-w-md border border-neutral-700 bg-black text-white"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="px-4 py-3 border-b border-neutral-800 flex items-center justify-between gap-3">
          <h2 className="text-sm font-medium text-white">Resolver Settings</h2>
          <button
            type="button"
            onClick={onClose}
            aria-label="Close settings"
            className="p-1 text-neutral-400 hover:text-white cursor-pointer"
          >
            <X className="w-4 h-4" strokeWidth={1.6} />
          </button>
        </div>
        <div className="p-4 space-y-4">
          <div className="space-y-1.5">
            <label htmlFor="cf-proxy-input" className="block text-xs text-neutral-300">
              {isTauriApp()
                ? 'CurseForge API Key or Proxy URL (optional)'
                : 'CurseForge Proxy URL (optional)'}
            </label>
            <input
              id="cf-proxy-input"
              type="text"
              spellCheck={false}
              value={draft}
              onChange={(e) => setDraft(e.target.value)}
              placeholder={
                isTauriApp()
                  ? '$2a$10$... or https://your-proxy.example.com/v1'
                  : 'https://your-proxy.example.com/v1'
              }
              className="w-full h-8 px-2.5 border border-neutral-800 bg-black font-mono text-[11px] text-white placeholder:text-neutral-600 focus:border-neutral-500 focus:outline-none"
            />
            <p className="text-[11px] leading-relaxed text-neutral-500">
              {webRawKeyWarning ? (
                <span className="text-neutral-300">
                  Direct API keys only work inside the desktop <code className="font-mono text-white">Indexa.exe</code> (browser CORS blocks direct CurseForge requests). On the web, supply an <code className="font-mono text-white">https://</code> proxy URL.
                </span>
              ) : isTauriApp() ? (
                <>
                  Modrinth resolves directly without credentials. Paste your CurseForge API key (quotes optional) or a proxy exposing <code className="font-mono text-neutral-300">/mods/search</code>.
                </>
              ) : (
                <>
                  Modrinth resolves directly without credentials. Leave blank to skip CurseForge safely, or supply a proxy exposing <code className="font-mono text-neutral-300">/mods/search</code>.
                </>
              )}
            </p>
          </div>
          <div className="pt-2 border-t border-neutral-900 flex flex-wrap items-center justify-between gap-2">
            <button
              type="button"
              onClick={() => {
                clearResolverCache();
                setCacheNotice('Lookup cache cleared (0 mods).');
              }}
              className="h-8 px-2.5 border border-neutral-800 bg-black text-xs text-neutral-300 hover:border-neutral-500 hover:text-white transition-colors cursor-pointer"
            >
              Clear Cache
            </button>
            <div className="flex items-center gap-2">
              {hasScan ? (
                <button
                  type="button"
                  onClick={() => {
                    onSave(draft);
                    onReResolve();
                    onClose();
                  }}
                  className="h-8 px-3 border border-neutral-700 bg-black text-xs text-white hover:bg-white hover:text-black transition-colors cursor-pointer"
                >
                  Save &amp; Re-resolve
                </button>
              ) : null}
              <button
                type="button"
                onClick={() => {
                  onSave(draft);
                  onClose();
                }}
                className="h-8 px-3 border border-white bg-white text-black text-xs font-medium hover:bg-neutral-200 transition-colors cursor-pointer"
              >
                Save
              </button>
            </div>
          </div>
          <p className="font-mono text-[11px] text-neutral-500">{cacheNotice}</p>
        </div>
      </div>
    </div>
  );
}
