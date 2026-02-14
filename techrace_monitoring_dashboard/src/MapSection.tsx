import { useState } from "react";
import LeafletMap from "./LeafletMap";
import MapLibreMap from "./MaplibreMap";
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
	const [useMapLibre, setUseMapLibre] = useState(true);

  const [camera, setCamera] = useState({
    center: [72.8777, 19.0760] as [number, number],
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
				/>
      ) : (
        <LeafletMap {...props} 
					camera={camera}
			    setCamera={setCamera}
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
