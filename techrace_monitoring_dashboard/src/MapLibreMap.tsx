// src/MapLibreMap.tsx
import { useEffect, useRef } from "react";
import maplibregl from "maplibre-gl";
import "maplibre-gl/dist/maplibre-gl.css";
import type { Team } from "./types";
import pinSvg from "./assets/pin.svg";

/* The overlays you asked to include */
import MapSearch from "./MapSearch";
import FocusedTeamPanel from "./FocusedTeamPanel";
import MapStreamingIndicator from "./MapStreamingIndicator";
import SecureClueControl from "./SecureClueControl";

interface Props {
  teams: Record<string, Team>;
  focusedTeamId: string | null;
  onSearchFocus: (teamId: string) => void;
  followedTeamId: string | null;
  onFollow: (id: string | null) => void;
  isLeaderboardOpen: boolean;
  onError?: () => void;
  camera: {
    center: [number, number];
    zoom: number;
    pitch: number;
    bearing: number;
  };
  setCamera: (c: any) => void;
  onRevealClues: () => Promise<void>;
  onHideClues: () => void;
  clues: Record<string, any>;
  cluesUnlocked: boolean;
}

/* Color palette and helper (keeps parity with LeafletMap) */
const teamColors = [
  "#00E0FF", // cyan
  "#FF4D4D", // red
  "#00FFB2", // green
  "#FFD700", // gold
  "#FF8C00", // orange
  "#9B5CFF", // purple
  "#1E90FF", // blue
  "#FF69B4", // pink
];

const getTeamColor = (teamId: string) => {
  const parts = teamId.split("-");
  const n = parts.length > 1 && !Number.isNaN(Number(parts[1]))
    ? Number(parts[1])
    : [...teamId].reduce((s, c) => s + c.charCodeAt(0), 0);
  return teamColors[n % teamColors.length];
};

/* Create DOM element for a marker (re-uses your pin svg) */
const createPinElement = (teamId: string, isFocused: boolean, rankIndex: number | null) => {
  const color = rankIndex === 0
    ? "#FFD700"
    : rankIndex === 1
    ? "#C0C0C0"
    : rankIndex === 2
    ? "#CD7F32"
    : getTeamColor(teamId);

  const size = isFocused ? 38 : rankIndex !== null ? 34 : 30;

  const wrapper = document.createElement("div");
  wrapper.className = "maplibre-pin-wrapper";

  const img = document.createElement("img");
  img.src = pinSvg;
  img.style.width = `${size}px`;
  img.style.filter = `brightness(0) saturate(100%) invert(1) drop-shadow(0 0 6px ${color})`;
  img.style.display = "block";

  wrapper.appendChild(img);

  if (isFocused) {
    wrapper.style.transform = "scale(1.15)";
    wrapper.style.filter = `drop-shadow(0 0 12px ${color})`;
  }

  return wrapper;
};

/* Local MapLibre controls overlay (uses mapRef) */
function MapLibreControls({ mapRef, teams }: { mapRef: React.MutableRefObject<maplibregl.Map | null>, teams: Record<string, Team> }) {
  const zoomIn = () => {
    const map = mapRef.current;
    if (!map) return;
    map.zoomIn();
  };
  const zoomOut = () => {
    const map = mapRef.current;
    if (!map) return;
    map.zoomOut();
  };
  const resetView = () => {
    const map = mapRef.current;
    if (!map) return;
    map.easeTo({ center: [72.8777, 19.0760], zoom: 13, pitch: 0, bearing: 0 });
  };
  const fitAll = () => {
    const map = mapRef.current;
    if (!map) return;
    const coords = Object.values(teams)
      .filter(t => t.last_lat !== -999 && t.last_lng !== -999)
      .map(t => [t.last_lng, t.last_lat] as [number, number]);
    if (coords.length === 0) return;
    const bounds = coords.reduce((b, c) => {
      return b.extend(c as [number, number]);
    }, new maplibregl.LngLatBounds(coords[0], coords[0]));
    map.fitBounds(bounds, { padding: 80, pitch: 60, bearing: 0 });
  };

  return (
    <div className="absolute top-1/2 right-4 -translate-y-1/2 z-[1000]">
      <div className="bg-[#0F1A2B]/95 backdrop-blur-md border border-cyan-500/20 rounded-xl p-2 flex flex-col gap-2 shadow-[0_0_20px_rgba(0,224,255,0.12)]">
        <button
          onClick={zoomIn}
          className="w-9 h-9 flex items-center justify-center text-cyan-300 bg-white/5 border border-cyan-500/20 rounded-lg hover:bg-cyan-500/10 transition"
          title="Zoom In"
        >
          ＋
        </button>
        <button
          onClick={zoomOut}
          className="w-9 h-9 flex items-center justify-center text-cyan-300 bg-white/5 border border-cyan-500/20 rounded-lg hover:bg-cyan-500/10 transition"
          title="Zoom Out"
        >
          －
        </button>

        <button
          onClick={fitAll}
          className="w-9 h-9 flex items-center justify-center text-cyan-300 bg-white/5 border border-cyan-500/20 rounded-lg hover:bg-cyan-500/10 transition"
          title="Fit All Teams"
        >
          ◎
        </button>

        <button
          onClick={resetView}
          className="w-9 h-9 flex items-center justify-center text-cyan-300 bg-white/5 border border-cyan-500/20 rounded-lg hover:bg-cyan-500/10 transition"
          title="Reset View"
        >
          ⌂
        </button>
      </div>
    </div>
  );
}

export default function MapLibreMap({
  teams,
  focusedTeamId,
  onSearchFocus,
  followedTeamId,
  onFollow,
  isLeaderboardOpen,
  onError,
  camera,
  setCamera,
  onHideClues,
  clues,
  cluesUnlocked,
}: Props) {
  const containerRef = useRef<HTMLDivElement | null>(null);
  const mapRef = useRef<maplibregl.Map | null>(null);
  const markersRef = useRef<Record<string, maplibregl.Marker>>({});
  const clueMarkerRefs = useRef<Record<string, maplibregl.Marker>>({});

  // initialize map
  useEffect(() => {
    if (!containerRef.current) return;

    let map: maplibregl.Map;
    try {
      map = new maplibregl.Map({
        container: containerRef.current,
        style: "https://tiles.openfreemap.org/styles/liberty",
        center: [camera.center[1], camera.center[0]],
        zoom: camera.zoom,
        pitch: camera.pitch,
        bearing: camera.bearing,
        // antialias: true,
      });

      mapRef.current = map;

      map.on("error", (e) => {
        console.error("MapLibre error", e);
        if (onError) onError();
      });

      map.on("load", () => {
        
      });

      map.on("moveend", () => {
        const center = map.getCenter();
        setCamera({
          center: [center.lat, center.lng],
          zoom: map.getZoom(),
          pitch: map.getPitch(),
          bearing: map.getBearing(),
        });
        console.log(center);
      });
    } catch (err) {
      console.error("MapLibre initialization failed", err);
      if (onError) onError();
      return;
    }

    return () => {
      // cleanup markers & map
      Object.values(markersRef.current).forEach((m) => m.remove());
      markersRef.current = {};
      Object.values(clueMarkerRefs.current).forEach((m) => m.remove());
      clueMarkerRefs.current = {};
      mapRef.current?.remove();
      mapRef.current = null;
    };
  }, []);

  // markers: add/update/remove
  useEffect(() => {
    const map = mapRef.current;
    if (!map) return;

    const rankedTeams = Object.entries(teams)
      .map(([id, t]) => ({ id, ...t }))
      .sort((a, b) => b.score - a.score);
    const topThree = rankedTeams.slice(0, 3).map((t) => t.id);

    // remove deleted teams
    const currentIds = new Set(Object.keys(teams));
    Object.keys(markersRef.current).forEach((id) => {
      if (!currentIds.has(id)) {
        markersRef.current[id].remove();
        delete markersRef.current[id];
      }
    });

    // add/update markers
    Object.entries(teams)
      .filter(([_, team]) => team.last_lat !== -999 && team.last_lng !== -999)
      .forEach(([id, team]) => {
        const isFocused = focusedTeamId === id;
        const rankIndex = topThree.indexOf(id);
        const isTopThree = rankIndex !== -1;
        const lngLat: [number, number] = [team.last_lng, team.last_lat];

        if (markersRef.current[id]) {
          // update marker position and element appearance
          markersRef.current[id].setLngLat(lngLat);
          const el = markersRef.current[id].getElement();
          const newEl = createPinElement(id, isFocused, isTopThree ? rankIndex : null);
          // replace inner children while keeping marker instance
          el.innerHTML = "";
          Array.from(newEl.childNodes).forEach((child) => el.appendChild(child.cloneNode(true)));
          if (isFocused) {
            el.style.transform = "scale(1.15)";
            el.style.filter = `drop-shadow(0 0 12px ${getTeamColor(id)})`;
          } else {
            el.style.transform = "";
            el.style.filter = "";
          }
        } else {
          // create new marker
          const el = createPinElement(id, isFocused, isTopThree ? rankIndex : null);
          const popup = new maplibregl.Popup({ offset: 12 })
            .setHTML(`<strong>${team.name}</strong><br/>Clue ${team.current_clue_no}`);

          const marker = new maplibregl.Marker({ element: el })
            .setLngLat(lngLat)
            .setPopup(popup)
            .addTo(map);

          markersRef.current[id] = marker;
          marker.setPopup(popup);
        }
      });
  }, [teams, focusedTeamId]);

  // focus handler (one-time pan+zoom)
  useEffect(() => {
    const map = mapRef.current;
    if (!map) return;
    if (!focusedTeamId) return;

    const team = teams[focusedTeamId];
    if (!team) return;
    if (team.last_lat === -999 || team.last_lng === -999) return;

    map.easeTo({
      center: [team.last_lng, team.last_lat],
      zoom: 17,
      duration: 800,
    });
  }, [focusedTeamId]);

  // follow handler (center on updates)
  useEffect(() => {
    const map = mapRef.current;
    if (!map) return;
    if (!followedTeamId) return;

    const team = teams[followedTeamId];
    if (!team) return;
    if (team.last_lat === -999) return;

    map.easeTo({
      center: [team.last_lng, team.last_lat],
      duration: 600,
    });
  }, [teams, followedTeamId]);

  // resize handler when leaderboard toggles
  useEffect(() => {
    const map = mapRef.current;
    if (!map) return;
    setTimeout(() => map.resize(), 320); // wait for UI transition
  }, [isLeaderboardOpen]);

  // auto popup on focus
  useEffect(() => {
    Object.values(markersRef.current).forEach((m) => {
      const popup = m.getPopup();
      if (popup && popup.isOpen()) popup.remove();
    });

    if (!focusedTeamId) return;

    const marker = markersRef.current[focusedTeamId];
    if (marker) {
      marker.togglePopup();
    }
  }, [focusedTeamId]);

  // Parent clue markers (from MapSection clues / cluesUnlocked)
  useEffect(() => {
    const map = mapRef.current;
    if (!map) return;

    Object.values(clueMarkerRefs.current).forEach((m) => m.remove());
    clueMarkerRefs.current = {};

    if (!cluesUnlocked) return;

    const entries = Array.isArray(clues)
      ? clues.map((c: any, i: number) => [String(i), c] as const)
      : Object.entries(clues);
    entries.forEach(([id, clue]) => {
      if (!clue?.location) return;
      const lngLat: [number, number] = [clue.location.long, clue.location.lat];
      const popup = new maplibregl.Popup({ offset: 12 })
        .setHTML(`<strong>Clue ${clue.cid ?? id}</strong><br/>${clue.clue ?? ""}`);
      const marker = new maplibregl.Marker()
        .setLngLat(lngLat)
        .setPopup(popup)
        .addTo(map);
      clueMarkerRefs.current[id] = marker;
    });
  }, [cluesUnlocked, clues]);

  return (
    <div className="w-full h-full relative">
      {/* Map container */}
      <div ref={containerRef} className="w-full h-full" />

      {/* Floating map overlays — DOM elements on top of the canvas */}
      <MapSearch teams={teams} onSearchFocus={onSearchFocus} />

      <FocusedTeamPanel
        teamId={focusedTeamId}
        teams={teams}
        onClose={() => onSearchFocus("")}
        onFollow={onFollow}
        followedTeamId={followedTeamId}
      />

      <MapStreamingIndicator intervalMs={1000} />

      {/* MapLibre-specific controls*/}
      <MapLibreControls mapRef={mapRef} teams={teams} />

      <SecureClueControl
        onHideClues={onHideClues}
        mapLibreRef={mapRef}
      />

    </div>
  );
}
