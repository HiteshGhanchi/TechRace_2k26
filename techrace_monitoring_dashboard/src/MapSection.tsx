import { useState } from "react";
import LeafletMap from "./LeafletMap";
import MapLibreMap from "./MapLibreMap";
import type { Team } from "./types";

interface Props {
  teams: Record<string, Team>;
  focusedTeamId: string | null;
  onSearchFocus: (teamId: string) => void;
  followedTeamId: string | null;
  onFollow: (id: string | null) => void;
  isLeaderboardOpen: boolean;
}

export default function MapSection(props: Props) {
	const [useMapLibre, setUseMapLibre] = useState(false);
  const [cluesUnlocked, setCluesUnlocked] = useState(true);
  const [clues, setClues] = useState<any[]>([]);

  async function revealClues() {
    // fetch clues from backend (server returns JSON array)
    const res = await fetch("/api/clues");
    const data = await res.json();
    setClues(data);
    setCluesUnlocked(true);
  }

  function hideClues() {
    setClues([]);
    setCluesUnlocked(false);
  }


  const [camera, setCamera] = useState({
    center: [19.12642, 72.85900] as [number, number],
    zoom: 13,
    pitch: 0,
    bearing: 0,
  });

  return (
    <div className="relative w-full h-full">

      {useMapLibre ? (
        <MapLibreMap {...props}
					camera={camera}
					setCamera={setCamera}
					onError={() => setUseMapLibre(false)}
          onRevealClues={revealClues}
          onHideClues={hideClues}
          clues={clues}
          cluesUnlocked={cluesUnlocked}
				/>
      ) : (
        <LeafletMap {...props} 
					camera={camera}
			    setCamera={setCamera}
          onRevealClues={revealClues}
          onHideClues={hideClues}
          clues={clues}
          cluesUnlocked={cluesUnlocked}
				/>
      )}

      {/* Optional Engine Switch Toggle */}
      <button
        onClick={() => setUseMapLibre(prev => !prev)}
        className="
          absolute
          top-4
          right-4
          z-[2000]
					rounded-lg
          bg-[#0F1A2B]
          border border-cyan-500/20
          text-cyan-300
          px-3 py-1
          text-xs
        "
      >
        {useMapLibre ? "Switch to 2D" : "Switch to 3D"}
      </button>

    </div>
  );
}
