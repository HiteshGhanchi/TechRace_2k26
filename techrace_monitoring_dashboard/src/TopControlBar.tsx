import { useEffect, useState } from "react";
import type { Team } from "./types";
import Tooltip from "./Tooltip";

interface Props {
  teams: Record<string, Team>;
}

export default function TopControlBar({ teams }: Props) {
  const [time, setTime] = useState(new Date());

  useEffect(() => {
    const interval = setInterval(() => {
      setTime(new Date());
    }, 1000);
    return () => clearInterval(interval);
  }, []);

  const activeTeams = Object.keys(teams).length;

  return (
    <div className="bg-[#0C1627] border-b border-cyan-500/10 px-6 py-2	">
			<div className="flex justify-between items-center">
				<div className="logo-glow-container" style={{height: '40px'}}>
					<div className="moving-gradient-png py-2"/>
				</div>
				{/* <h1 className="text-lg font-bold tracking-widest uppercase">
					TechRace 2k26
				</h1> */}

				<div className="flex items-center gap-5 text-sm">
					<div className="text-gray-400">
						Active Teams:
						<span className="ml-2 text-white font-semibold">
							{activeTeams}
						</span>
					</div>

					<div className="text-green-400 tracking-wider uppercase text-xs">
						System Stable
					</div>

					<div className="text-gray-400">
						{time.toLocaleTimeString()}
					</div>

						<Tooltip
							label="End session and logout"
							position="left"
							classname="
							text-red-400
							hover:bg-red-500/10
							hover:border-red-400
							border border-red-400/30
							shadow-[0_0_15px_rgba(220,38,38,0.15)]"
						>
							<button
								onClick={() => {
									localStorage.removeItem("admin_token");
									localStorage.removeItem("admin_role");
									window.location.reload();
								}}
								className="
								text-xs
								px-3 py-1
								border border-red-400/30
								rounded-md
								text-red-400
								hover:bg-red-500/10
								hover:border-red-400
								transition-all
								"
								>
								Logout
							</button>
						</Tooltip>
				</div>
			</div>
		</div>
  );
}