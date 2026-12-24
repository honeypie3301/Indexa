interface LandingViewProps {
  onOpenApp: () => void;
  onOpenDesktopInfo: () => void;
}

export function LandingView({ onOpenApp, onOpenDesktopInfo }: LandingViewProps) {
  return (
    <div className="relative min-h-dvh w-full bg-black text-white flex flex-col items-center justify-center px-6 overflow-hidden select-none">
      <div className="pointer-events-none fixed inset-0 bg-quota-pattern opacity-100" />
      <main className="relative z-10 max-w-4xl flex flex-col items-center text-center">
        <h1 className="font-editorial font-normal leading-none tracking-[-0.03em] text-white text-[clamp(3.75rem,11vw,8.5rem)] animate-title-in">
          Indexa
        </h1>
        <div className="mt-10 flex flex-col sm:flex-row items-stretch sm:items-center justify-center gap-3 w-full sm:w-auto animate-cta-in">
          <button
            type="button"
            onClick={onOpenDesktopInfo}
            className="min-h-[44px] px-7 border border-neutral-700 bg-black text-white text-sm tracking-[0.14em] uppercase transition-colors duration-150 hover:bg-white hover:text-black hover:border-white whitespace-nowrap shrink-0 cursor-pointer"
          >
            Desktop Engine
          </button>
          <button
            type="button"
            onClick={onOpenApp}
            className="min-h-[44px] px-7 border border-neutral-700 bg-black text-white text-sm tracking-[0.14em] uppercase transition-colors duration-150 hover:bg-white hover:text-black hover:border-white whitespace-nowrap shrink-0 cursor-pointer"
          >
            Open Web App
          </button>
        </div>
      </main>
      <p className="absolute bottom-6 inset-x-6 z-10 text-center text-xs tracking-wide text-neutral-500">
        Minecraft Java 1.13+ save scanner · NeoForge, Forge, Fabric, Quilt · Modrinth &amp; CurseForge links
      </p>
    </div>
  );
}
