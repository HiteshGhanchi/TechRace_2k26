// ClueDetailsOverlay.tsx

export interface ClueDetails {
  id?: string;
  cid: string;
  clue: string;
  clue_type?: string;
  hint1?: string;
  hint1_type?: string;
  hint2?: string;
  hint2_type?: string;
  location?: { lat: number; long: number } | null;
  updated_at?: string | null;
}

interface Props {
  clue: ClueDetails;
  onClose: () => void;
}

function HintContent({ content, type }: { content: string; type?: string }) {
  if (!content) return <span className="text-gray-500 italic">—</span>;
  const t = (type || "text").toLowerCase();
  if (t === "img" || t === "image") {
    return (
      <img
        src={content}
        alt="Hint"
        className="max-w-full max-h-48 rounded object-contain border border-gray-600"
      />
    );
  }
  return <span className="text-gray-200 break-words">{content}</span>;
}

export default function ClueDetailsOverlay({ clue, onClose }: Props) {
  const clueType = (clue.clue_type || "text").toLowerCase();
  const showClueAsImage = clueType === "img" || clueType === "image";

  return (
    <div className="absolute inset-0 z-[2150] flex items-center justify-center pointer-events-none">
      <div
        className="pointer-events-auto w-full max-w-md mx-4 bg-[#0F1A2B] border border-cyan-500/30 rounded-xl shadow-[0_0_24px_rgba(0,224,255,0.15)] overflow-hidden"
        onClick={(e) => e.stopPropagation()}
        onWheel={(e) => e.stopPropagation()}
      >
        <div className="px-4 py-3 border-b border-cyan-500/20 flex items-center justify-between">
          <h3 className="text-lg font-semibold text-cyan-300">
            Clue Details — {clue.cid}
          </h3>
          <button
            onClick={onClose}
            className="w-8 h-8 flex items-center justify-center rounded-lg bg-white/5 hover:bg-red-500/20 text-gray-400 hover:text-red-300 border border-gray-600 hover:border-red-500/40 transition"
            aria-label="Close"
          >
            ×
          </button>
        </div>

        <div className="p-4 space-y-4 max-h-[70vh] overflow-y-auto">
          <div>
            <label className="text-xs font-medium text-cyan-400/80 uppercase tracking-wider">
              Clue
            </label>
            <div className="mt-1 text-sm break-words min-w-0">
              {showClueAsImage ? (
                <img
                  src={clue.clue}
                  alt="Clue"
                  className="max-w-full max-h-40 rounded object-contain border border-gray-600"
                />
              ) : (
                <span className="text-gray-200 break-words">{clue.clue || "—"}</span>
              )}
            </div>
          </div>

          <div>
            <label className="text-xs font-medium text-cyan-400/80 uppercase tracking-wider">
              Hint 1 ({clue.hint1_type || "text"})
            </label>
            <div className="mt-1 text-sm break-words min-w-0">
              <HintContent content={clue.hint1 ?? ""} type={clue.hint1_type} />
            </div>
          </div>

          <div>
            <label className="text-xs font-medium text-cyan-400/80 uppercase tracking-wider">
              Hint 2 ({clue.hint2_type || "text"})
            </label>
            <div className="mt-1 text-sm break-words min-w-0">
              <HintContent content={clue.hint2 ?? ""} type={clue.hint2_type} />
            </div>
          </div>

          {clue.location && (
            <div>
              <label className="text-xs font-medium text-cyan-400/80 uppercase tracking-wider">
                Location
              </label>
              <div className="mt-1 text-sm text-gray-300">
                Lat: {clue.location.lat}, Long: {clue.location.long}
              </div>
            </div>
          )}

          {clue.updated_at && (
            <div>
              <label className="text-xs font-medium text-cyan-400/80 uppercase tracking-wider">
                Updated
              </label>
              <div className="mt-1 text-sm text-gray-400">
                {new Date(clue.updated_at).toLocaleString()}
              </div>
            </div>
          )}
        </div>
      </div>

      {/* Backdrop - click to close */}
      <div
        className="absolute inset-0 bg-black/50 -z-10 pointer-events-auto"
        onClick={onClose}
        onWheel={(e) => e.stopPropagation()}
        aria-hidden="true"
      />
    </div>
  );
}
