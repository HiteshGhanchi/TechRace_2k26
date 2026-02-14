// SecureClueControl.tsx
import React, { useState, useEffect, useRef } from "react";
import L from "leaflet";
import maplibregl from "maplibre-gl";
import ClueSearch from "./ClueSearch";
import ClueDetailsOverlay, { type ClueDetails } from "./ClueDetailsOverlay";

interface Clue extends ClueDetails {
  id: string;
}

interface Props {
  onHideClues: () => void;
  /** Leaflet map instance (when using LeafletMap) */
  map?: L.Map | null;
  /** Leaflet map ref (when using LeafletMap) - preferred for scroll zoom control */
  mapRef?: React.MutableRefObject<L.Map | null>;
  /** MapLibre map ref (when using MaplibreMap) */
  mapLibreRef?: React.MutableRefObject<maplibregl.Map | null>;
}

export default function SecureClueControl({ onHideClues, map, mapRef, mapLibreRef }: Props) {
  const [open, setOpen] = useState(false);
  const [password, setPassword] = useState("");
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const [clues, setClues] = useState<Clue[]>([]);
  const [isRevealed, setIsRevealed] = useState(false);
  const [selectedClueForDetails, setSelectedClueForDetails] = useState<Clue | null>(null);

  const clueMarkersRef = useRef<Record<string, L.Marker>>({});
  const clueMarkersMapLibreRef = useRef<Record<string, maplibregl.Marker>>({});

  // Disable map scroll zoom when overlay is open (fixes Leaflet wheel capture)
  useEffect(() => {
    const leafletMap = mapRef?.current ?? map;
    const mapLibre = mapLibreRef?.current;
    if (selectedClueForDetails) {
      leafletMap?.scrollWheelZoom?.disable?.();
      mapLibre?.scrollZoom?.disable?.();
    } else {
      leafletMap?.scrollWheelZoom?.enable?.();
      mapLibre?.scrollZoom?.enable?.();
    }
    return () => {
      leafletMap?.scrollWheelZoom?.enable?.();
      mapLibre?.scrollZoom?.enable?.();
    };
  }, [selectedClueForDetails, map, mapRef, mapLibreRef]);

  useEffect(() => {
    if (!isRevealed) {
      Object.values(clueMarkersRef.current).forEach((m: any) => m.remove());
      clueMarkersRef.current = {};
      Object.values(clueMarkersMapLibreRef.current).forEach((m) => m.remove());
      clueMarkersMapLibreRef.current = {};
      setClues([]);
      setSelectedClueForDetails(null);
      setPassword("");
      setError(null);
      setLoading(false);
      setOpen(false);
    }
  }, [isRevealed]);

  // Add markers when clues load (Leaflet or MapLibre)
  useEffect(() => {
    if (!isRevealed || clues.length === 0) return;

    const mapLibre = mapLibreRef?.current;
    if (mapLibre) {
      // MapLibre: remove old markers
      Object.values(clueMarkersMapLibreRef.current).forEach((m) => m.remove());
      clueMarkersMapLibreRef.current = {};

      clues.forEach((clue) => {
        if (!clue.location) return;
        const { lat, long } = clue.location;
        const lngLat: [number, number] = [long, lat];

        const popupContent = `
          <div style="font-size:12px;">
            <div style="font-weight:600; margin-bottom:4px;">Clue ${clue.cid}</div>
            <div>Lat: ${lat}</div>
            <div>Long: ${long}</div>
            <button id="view-details-ml-${clue.cid}" style="margin-top:6px;padding:4px 8px;background:#0ea5e9;border:none;color:white;font-size:11px;border-radius:4px;cursor:pointer;">View Details</button>
          </div>
        `;
        const popup = new maplibregl.Popup({ offset: 12 }).setHTML(popupContent);
        const marker = new maplibregl.Marker()
          .setLngLat(lngLat)
          .setPopup(popup)
          .addTo(mapLibre);
        clueMarkersMapLibreRef.current[clue.cid] = marker;

        popup.on("open", () => {
          const btn = document.getElementById(`view-details-ml-${clue.cid}`);
          if (btn) btn.onclick = () => setSelectedClueForDetails(clue);
        });
      });
      return;
    }

    const leafletMap = mapRef?.current ?? map;
    if (!leafletMap) return;

    // Leaflet: remove old first
    Object.values(clueMarkersRef.current).forEach((m) => m.remove());
    clueMarkersRef.current = {};

    clues.forEach((clue) => {
      if (!clue.location) return;

      const { lat, long } = clue.location;

      const marker = L.marker([lat, long]);

      const popupContent = `
        <div style="font-size:12px;">
          <div style="font-weight:600; margin-bottom:4px;">
            Clue ${clue.cid}
          </div>
          <div>Lat: ${lat}</div>
          <div>Long: ${long}</div>
          <button 
            id="view-details-${clue.cid}" 
            style="
              margin-top:6px;
              padding:4px 8px;
              background:#0ea5e9;
              border:none;
              color:white;
              font-size:11px;
              border-radius:4px;
              cursor:pointer;
            "
          >
            View Details
          </button>
        </div>
      `;

      marker.bindPopup(popupContent);

      marker.on("popupopen", () => {
        const btn = document.getElementById(
          `view-details-${clue.cid}`
        );

        if (btn) {
          btn.onclick = () => setSelectedClueForDetails(clue);
        }
      });

      marker.addTo(leafletMap);
      clueMarkersRef.current[clue.cid] = marker;
    });
  }, [clues, isRevealed, map, mapRef, mapLibreRef]);

  async function handleVerify(e?: React.FormEvent) {
    if (e) e.preventDefault();
    setLoading(true);
    setError(null);

    try {
      const res = await fetch(
        `${import.meta.env.VITE_BACKEND_URL}/api/game/clues`,
        {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ password }),
        }
      );

      const data = await res.json();

      if (!res.ok || data.status !== "1") {
        setError(data?.message || "Invalid password");
        setLoading(false);
        return;
      }

      setClues(data.clues || []);
      setIsRevealed(true);
      setOpen(false);
    } catch (err) {
      console.error(err);
      setError("Network error");
    } finally {
      setLoading(false);
      setPassword(""); // never store password
    }
  }

  function hideClues() {
    setIsRevealed(false);
    onHideClues?.();
  }

  return (
    <>
      {/* Danger button */}
      <div className="absolute bottom-[18px] right-[145px] z-[2100]">
        <button
          onClick={() => {
            if (isRevealed) {
              hideClues();
            } else {
              setOpen(true);
            }
          }}
          className={`
            px-4 py-1
            text-xs font-semibold
            rounded-md
            transition
            ${
              isRevealed
                ? "bg-red-700/20 border border-red-500 text-red-300 shadow-[0_0_14px_rgba(255,69,69,0.12)]"
                : "bg-red-600/80 border-2 border-red-600 text-red-200 hover:bg-red-600/10"
            }
          `}
        >
          {isRevealed ? "Hide Clues" : "View Clue Locations"}
        </button>
      </div>

      {/* Password Modal */}
      {open && (
        <div className="fixed inset-0 z-[2200] flex items-center justify-center">
          <div
            className="absolute inset-0 bg-black/60"
            onClick={() => setOpen(false)}
          />
          <form
            onSubmit={handleVerify}
            className="relative z-10 w-96 bg-[#0F1A2B] border border-red-700/20 p-6 rounded-xl"
          >
            <h3 className="text-lg font-bold text-red-300 mb-2">
              Reveal Clue Locations
            </h3>
            <p className="text-xs text-gray-400 mb-4">
              This action reveals sensitive clue locations. Enter password to continue.
            </p>

            <input
              autoFocus
              type="password"
              placeholder="Enter password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              className="w-full bg-white/3 border border-gray-700 rounded px-3 py-2 text-sm mb-3 focus:outline-none"
            />

            {error && (
              <div className="text-xs text-red-400 mb-2">{error}</div>
            )}

            <div className="flex justify-end gap-2">
              <button
                type="button"
                onClick={() => setOpen(false)}
                className="px-3 py-1 rounded text-sm border border-gray-600 text-gray-300"
              >
                Cancel
              </button>

              <button
                type="submit"
                disabled={loading}
                className="px-3 py-1 rounded text-sm bg-red-600 text-white disabled:opacity-60"
              >
                {loading ? "Verifying..." : "Reveal"}
              </button>
            </div>
          </form>
        </div>
      )}

      {/* Clue Details Overlay (centered on map) */}
      {selectedClueForDetails && (
        <ClueDetailsOverlay
          clue={selectedClueForDetails}
          onClose={() => setSelectedClueForDetails(null)}
        />
      )}

      {/* Clue Search + Markers */}
      {isRevealed && (
        <div className="absolute left-[690px] top-0 z-[2100]">
          <ClueSearch
            clues={clues}
            onSelect={(cid) => {
              const clue = clues.find((c) => c.cid === cid);
              if (!clue?.location) return;

              const mapLibre = mapLibreRef?.current;
              if (mapLibre) {
                mapLibre.flyTo({
                  center: [clue.location.long, clue.location.lat],
                  zoom: 17,
                  duration: 800,
                });
                clueMarkersMapLibreRef.current[cid]?.togglePopup();
              } else {
                const leafletMap = mapRef?.current ?? map;
                leafletMap?.setView(
                  [clue.location.lat, clue.location.long],
                  17,
                  { animate: true }
                );
                clueMarkersRef.current[cid]?.openPopup();
              }
            }}
          />
        </div>
      )}
    </>
  );
}
