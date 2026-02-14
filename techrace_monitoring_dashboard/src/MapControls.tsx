import { useMap } from "react-leaflet";
import type { Team } from "./types";
import Tooltip from "./Tooltip";

interface Props {
  teams: Record<string, Team>;
}

export default function MapControls({ teams }: Props) {
  const map = useMap();

  const zoomIn = () => map.zoomIn();
  const zoomOut = () => map.zoomOut();

  const fitAll = () => {
    const coords = Object.values(teams)
      .filter(t => t.last_lat !== -999 && t.last_lng !== -999)
      .map(t => [t.last_lat, t.last_lng] as [number, number]);

    if (coords.length === 0) return;

    map.fitBounds(coords, { padding: [50, 50] });
  };

  const resetView = () => {
    map.setView([19.0760, 72.8777], 13);
  };

  return (
    <div className="absolute top-1/2 right-4 -translate-y-1/2 z-[1000]">

      <div className="
        bg-[#0F1A2B]/95
        backdrop-blur-md
        border border-cyan-500/20
        rounded-xl
        p-2
        flex flex-col gap-2
        shadow-[0_0_20px_rgba(0,224,255,0.15)]
      ">

        <ControlButton onClick={zoomIn} label="Zoom In">
					＋
				</ControlButton>

				<ControlButton onClick={zoomOut} label="Zoom Out">
					－
				</ControlButton>

				<ControlButton onClick={fitAll} label="Fit All Teams">
					◎
				</ControlButton>

				<ControlButton onClick={resetView} label="Reset View">
					⌂
				</ControlButton>


      </div>
    </div>
  );
}

function ControlButton({
  onClick,
  children,
  label,
}: {
  onClick: () => void;
  children: React.ReactNode;
  label: string;
}) {
  return (
    <div className="relative group">
			<Tooltip label={label} position="left">
				<button
					onClick={onClick}
					className="
					w-9 h-9
					flex items-center justify-center
					text-sm
					text-cyan-300
					bg-white/5
					border border-cyan-500/20
					rounded-lg
					hover:bg-cyan-500/10
						hover:border-cyan-400
						hover:shadow-[0_0_12px_rgba(0,224,255,0.4)]
						transition-all
						"
						>
					{children}
				</button>
			</Tooltip>
    </div>
  );
}
