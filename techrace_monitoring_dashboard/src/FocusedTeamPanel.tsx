import type { Team } from "./types";

interface Props {
  teamId: string | null;
  teams: Record<string, Team>;
  followedTeamId: string | null;
  onFollow: (id: string | null) => void;
  onClose: () => void;
}

export default function FocusedTeamPanel({
  teamId,
  teams,
  onClose,
	followedTeamId,
	onFollow,
}: Props) {
  if (!teamId) return null;

  const team = teams[teamId];
  if (!team) return null;

  return (
    <div className="absolute bottom-6 left-6 w-72 z-[1000]">

      <div className="
        bg-[#0F1A2B]/95
        backdrop-blur-md
        border border-cyan-500/20
        rounded-xl
        p-4
        shadow-[0_0_20px_rgba(0,224,255,0.15)]
        relative
      ">

        {/* Close Button */}
        <button
          onClick={onClose}
          className="
            absolute top-2 right-2
            text-gray-400
            hover:text-red-400
            text-xs
            transition
          "
        >
          ✕
        </button>

        {/* Team Name */}
        <h3 className="text-sm font-bold text-cyan-400 tracking-wide">
          {team.name}
        </h3>

        {/* Team ID */}
        <p className="text-xs text-gray-400 mb-3 numeric">
          {teamId}
        </p>
				
				<p className="text-xs text-gray-500 mb-3">
					{team.members}
				</p>

        {/* Stats */}
        <div className="space-y-1 text-sm">
          <div className="flex justify-between">
            <span className="text-gray-400">Score</span>
            <span className="text-green-400 font-semibold">
              {team.score} PTS
            </span>
          </div>

          <div className="flex justify-between">
            <span className="text-gray-400">Balance</span>
            <span className="numeric">{team.balance}</span>
          </div>

          <div className="flex justify-between">
            <span className="text-gray-400">Clue</span>
            <span>{team.current_clue_no}</span>
          </div>

          <div className="flex justify-between">
            <span className="text-gray-400">State</span>
            <span
              className={
                team.state === "Playing"
                  ? "text-green-400"
                  : team.state === "WaitingForGameStart"
                    ? "text-yellow-300" 
                    : "text-red-400"
              }
            >
              {team.state}
            </span>
          </div>
        </div>
			<div className="mt-4 flex gap-2">

				<button
					onClick={() =>
						followedTeamId === teamId
							? onFollow(null)
							: onFollow(teamId!)
					}
					className={`
						text-xs
						px-3 py-1.5
						rounded-md
						transition-all
						border
						${
							followedTeamId === teamId
								? "bg-purple-600/20 border-purple-400 text-purple-300 shadow-[0_0_14px_rgba(168,85,247,0.6)]"
								: "border-purple-400/40 text-purple-300 hover:shadow-[0_0_8px_rgba(168,85,247,0.4)]"
						}
					`}
				>
					{followedTeamId === teamId ? "Unfollow" : "Follow"}
				</button>

			</div>
      </div>
    </div>
  );
}
