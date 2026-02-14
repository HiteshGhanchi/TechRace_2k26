import { useEffect, useRef, useState } from "react";
import { ref, onChildAdded, onChildChanged, onChildRemoved } from "firebase/database";
import { db } from './firebase'
import MapSection from "./MapSection";
import LeaderboardSection from "./LeaderboardSection";
import type { Team } from "./types";
import TopControlBar from "./TopControlBar";

export default function AdminDashboard() {
  const [teams, setTeams] = useState<Record<string, Team>>({});
	const [focusedTeamId, setFocusedTeamId] = useState<string | null>(null);
	const [followedTeamId, setFollowedTeamId] = useState<string | null>(null);
	const [leftWidth, setLeftWidth] = useState(70);
	const [isLeaderboardOpen, setIsLeaderboardOpen] = useState(true);
	const [previousWidth, setPreviousWidth] = useState(30); // percentage
	const containerRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
		const teamsRef = ref(db, "teams");
		
		onChildRemoved(teamsRef, (snapshot) => {
			setTeams(prev => {
				const updated = { ...prev };
				delete updated[snapshot.key as string];
				return updated;
			});
		});

    const unsubscribeAdd = onChildAdded(teamsRef, (snapshot) => {
      setTeams((prev) => ({
        ...prev,
        [snapshot.key as string]: snapshot.val() as Team,
      }));
    });

    const unsubscribeChange = onChildChanged(teamsRef, (snapshot) => {
      setTeams((prev) => ({
        ...prev,
        [snapshot.key as string]: snapshot.val() as Team,
      }));
    });

    return () => {
      unsubscribeAdd();
      unsubscribeChange();
    };
  }, []);

	const startResizing = () => {
    const handleMouseMove = (e: MouseEvent) => {
      if (!containerRef.current) return;

      const containerWidth = containerRef.current.offsetWidth;
      const newWidth = (e.clientX / containerWidth) * 100;
			const leaderboardMinPercent = (430 / containerWidth) * 100;

			if (
				newWidth > 20 &&
				newWidth < 100 - leaderboardMinPercent
			) {
				setLeftWidth(newWidth);
			}
    };

    const stopResizing = () => {
      window.removeEventListener("mousemove", handleMouseMove);
      window.removeEventListener("mouseup", stopResizing);
    };

    window.addEventListener("mousemove", handleMouseMove);
    window.addEventListener("mouseup", stopResizing);
  };


	return (
		<div className="h-screen flex flex-col bg-[var(--tr-bg-primary)]">

			{/* Top Control Bar */}
			<TopControlBar
				teams={teams}
			/>

			{/* Main Content */}
			<div
				ref={containerRef}
				className="relative flex flex-1 overflow-hidden"
			>
				{/* MAP */}
				<div
					style={{
						width: isLeaderboardOpen ? `${leftWidth}%` : "100%",
					}}
					className="h-full"
				>
					<MapSection
						teams={teams}
						focusedTeamId={focusedTeamId}
						followedTeamId={followedTeamId}
						onSearchFocus={setFocusedTeamId}
						onFollow={setFollowedTeamId}
						isLeaderboardOpen={isLeaderboardOpen}
					/>
				</div>

				{/* DIVIDER */}
				{isLeaderboardOpen && (
					<div
						onMouseDown={startResizing}
						className="w-2 cursor-col-resize bg-cyan-500/10 hover:bg-cyan-400/40 transition shrink-0"
					/>
				)}

				{/* LEADERBOARD */}
				{isLeaderboardOpen && (
					<div
						className="h-full min-w-[430px]"
						style={{
							width: `${100 - leftWidth}%`,
						}}
					>
						<LeaderboardSection
							teams={teams}
							focusedTeamId={focusedTeamId}
							followedTeamId={followedTeamId}
							onFocus={setFocusedTeamId}
							onFollow={setFollowedTeamId}
						/>
					</div>
				)}

			</div>
			{/* TOGGLE BUTTON */}
			<button
				onClick={() => {
					if (isLeaderboardOpen) {
						setPreviousWidth(leftWidth);
						setIsLeaderboardOpen(false);
					} else {
						setIsLeaderboardOpen(true);
						setLeftWidth(previousWidth);
					}
				}}
				className="
					absolute
					top-1/2
					-translate-y-1/2
					right-0
					z-50
					bg-[#0F1A2B]
					border border-cyan-500/20
					rounded-l-full
					w-8 h-12
					flex items-center justify-center
					text-cyan-300
					hover:shadow-[0_0_12px_rgba(0,224,255,0.4)]
					transition-all
				"
			>
				{isLeaderboardOpen ? "›" : "‹"}
			</button>

		</div>
	);

}
