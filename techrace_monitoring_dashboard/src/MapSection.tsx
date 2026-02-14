import { MapContainer, TileLayer, Marker, Popup, useMap } from "react-leaflet";
import type { Team } from "./types";
import { useEffect } from "react";
import pinSvg from "./assets/pin.svg";
import L from "leaflet";
import MapSearch from "./MapSearch";
import FocusedTeamPanel from "./FocusedTeamPanel";
import MapStreamingIndicator from "./MapStreamingIndicator";
import MapControls from "./MapControls";

interface Props {
  teams: Record<string, Team>;
  focusedTeamId: string | null;
  onSearchFocus: (teamId: string) => void;
  followedTeamId: string | null;
  onFollow: (id: string | null) => void;
  isLeaderboardOpen: boolean;
}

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
  const index = parseInt(teamId.split('-')[1], 10) % teamColors.length;
  return teamColors[index];
};

const createPinIcon = (teamId: string, isFocused: boolean, rankIndex: number | null) => {
  let color = getTeamColor(teamId);

  if (rankIndex === 0) color = "#FFD700";      // Gold
  if (rankIndex === 1) color = "#C0C0C0";      // Silver
  if (rankIndex === 2) color = "#CD7F32";      // Bronze

  const size = isFocused ? 38 : rankIndex !== null ? 34 : 30;

  const svg = `
    <div class="pin-wrapper ${isFocused ? "focused" : ""}">
      <img src="${pinSvg}"
           style="
             filter: brightness(0) saturate(100%) invert(1)
                     drop-shadow(0 0 6px ${color});
             width: ${size}px;
           " />
    </div>
  `;


  return L.divIcon({
    html: svg,
    className: "",
    iconSize: isFocused ? [36, 36] : [30, 30],
    iconAnchor: isFocused ? [18, 36] : [15, 30],
  });
};

function FocusHandler({teams, focusedTeamId}: any) {
  const map = useMap();

  useEffect(() => {
    if (!focusedTeamId) return;

    const team = teams[focusedTeamId];
    if (!team) return;

    if (team.last_lat === -999 || team.last_lng === -999) return;

    map.setView([team.last_lat, team.last_lng], 17, {
      animate: true,
    });

  }, [focusedTeamId]);

  return null;
}

function FollowHandler({ teams, followedTeamId }: any) {
  const map = useMap();

  useEffect(() => {
    if (!followedTeamId) return;

    const team = teams[followedTeamId];
    if (!team) return;
    if (team.last_lat === -999) return;

    map.setView([team.last_lat, team.last_lng], map.getZoom(), {
      animate: true,
    });

  }, [teams, followedTeamId]);

  return null;
}


function MapResizeHandler({ trigger }: { trigger: any }) {
  const map = useMap();

  useEffect(() => {
    setTimeout(() => {
      map.invalidateSize();
    }, 300); // match collapse animation duration
  }, [trigger]);

  return null;
}

export default function MapSection({
  teams,
  focusedTeamId,
  onSearchFocus,
  followedTeamId,
  onFollow,
  isLeaderboardOpen
}: Props) {
  const rankedTeams = Object.entries(teams)
  .map(([id, team]) => ({ id, ...team }))
  .sort((a, b) => b.score - a.score);

  const topThree = rankedTeams.slice(0, 3).map(t => t.id);

  return (
    <div className="h-full">
      <MapContainer
        center={[19.0760, 72.8777]}
        zoom={13}
        zoomControl={false}
        attributionControl={false}
        className="h-full w-full"
      >
        <TileLayer
          attribution='&copy; OpenStreetMap & Stadia Maps'
          url="https://tiles.stadiamaps.com/tiles/alidade_smooth_dark/{z}/{x}/{y}{r}.png"
        />
        <FocusHandler
          teams={teams}
          focusedTeamId={focusedTeamId}
          
        />
        <FollowHandler
          teams={teams}
          followedTeamId={followedTeamId}
        />
        <MapResizeHandler trigger={isLeaderboardOpen} />

        <MapSearch
          teams={teams}
          onSearchFocus={(id) => onSearchFocus(id)}
        />

        <FocusedTeamPanel
          teamId={focusedTeamId}
          teams={teams}
          onClose={() => onSearchFocus("")}
          onFollow={onFollow}
          followedTeamId={followedTeamId}
        />

        <MapControls teams={teams} />
        <MapStreamingIndicator />

        {Object.entries(teams)
          .filter(([_, team]) => team.last_lat !== -999 && team.last_lng !== -999)
          .map(([id, team]) => {
            const isFocused = focusedTeamId === id;
            const rankIndex = topThree.indexOf(id);
            const isTopThree = rankIndex !== -1;            
            
            return(
              <Marker
                key={id}
                position={[team.last_lat, team.last_lng]}
                icon={createPinIcon(
                    id,
                    isFocused,
                    isTopThree ? rankIndex : null
                  )}
                >
                <Popup>
                  <strong>{team.name}</strong>
                  <br />
                  {team.score} PTS
                </Popup>
              </Marker>
            )})}
      </MapContainer>
    </div>
  );
}