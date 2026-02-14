interface Props {
  intervalMs?: number;
}

export default function MapStreamingIndicator({ intervalMs = 1000 }: Props) {
  return (
    <div className="absolute bottom-4 right-4 z-[1000]">

      <div className="
        bg-[#0F1A2B]/90
        backdrop-blur-md
        border border-cyan-500/20
        rounded-lg
        px-3 py-1.5
        text-xs
        flex items-center gap-2
        shadow-[0_0_15px_rgba(0,224,255,0.1)]
      ">

        <span className="flex items-center gap-1 text-red-400 uppercase tracking-wider">
          <span className="w-2 h-2 bg-red-500 rounded-full animate-pulse"></span>
          Live
        </span>

        <span className="text-gray-400">
          {intervalMs}ms
        </span>

      </div>
    </div>
  );
}
