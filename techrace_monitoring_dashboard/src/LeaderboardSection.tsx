import Tooltip from "./Tooltip";
import type { Team } from "./types";

interface Props {
  teams: Record<string, Team>;
  focusedTeamId: string | null;
  followedTeamId: string | null;
  onFocus: (id: string) => void;
  onFollow: (id: string | null) => void;
}

export default function LeaderboardSection({ teams, onFocus, followedTeamId, focusedTeamId, onFollow }: Props) {
  const sortedTeams = Object.entries(teams)
    .map(([id, team]) => ({ id, ...team }))
    .sort((a, b) => {
      
      // Sort by current clue (descending)
      if (b.current_clue_no !== a.current_clue_no) {
        return b.current_clue_no - a.current_clue_no;
      }

      // If same clue, sort by timestamp (ascending = earlier wins)
      const timeA = a.prev_clue_solved_timestamp ? Date.parse(a.prev_clue_solved_timestamp) : Infinity;
      const timeB = b.prev_clue_solved_timestamp ? Date.parse(b.prev_clue_solved_timestamp) : Infinity;
      console.log(a.prev_clue_solved_timestamp, b.prev_clue_solved_timestamp);
      console.log(timeA, timeB);
      console.log(timeA - timeB);
      return timeA - timeB;
    });

  return (
    <div className="h-full bg-[var(--tr-bg-primary)] overflow-hidden border-l border-cyan-500/10">

      {/* Sticky Header */}
      <div className="
        sticky top-0 z-20
        bg-[var(--tr-bg-primary)]
        px-6 pt-5 pb-3
        border-b border-cyan-500/10
      ">

        <div className="flex items-center justify-between">

          <h2 className="text-xl font-bold tracking-widest uppercase text-cyan-400">
            Leaderboard
          </h2>

          <div className="flex items-center gap-2 text-xs tracking-widest uppercase text-red-400">
            <span className="relative flex h-2 w-2">
              <span className="animate-ping absolute inline-flex h-full w-full rounded-full bg-red-500 opacity-75"></span>
              <span className="relative inline-flex rounded-full h-2 w-2 bg-red-600"></span>
            </span>
            Live
          </div>

        </div>

        {/* Column Headers */}
        <div className="grid grid-cols-[30px_minmax(120px,_1fr)_1fr_1fr_65px] items-center gap-2 mt-4 text-xs text-gray-500 uppercase tracking-wider">
          <div>#</div>
          <div>Team</div>
          <div>Members</div>
          <div>Clue</div>
          <div className="text-right">Action</div>
        </div>

      </div>

      <div className="overflow-y-auto overflow-x-hidden h-[calc(100%-110px)] px-6 py-4 space-y-3">
        {sortedTeams.map((team, index) => {

          return (
            <div
              key={team.id}
              className="
                bg-[#0F1A2B]
                rounded-lg
                px-4 py-3
                border border-cyan-500/10
                hover:border-cyan-400/40
                transition-all
              "
            >
              <div className="grid grid-cols-[30px_minmax(120px,_1fr)_1fr_1fr_65px] items-center gap-2">

                {/* Rank */}
                <div
                  className={`
                    text-lg font-bold
                    ${
                      index === 0
                        ? "text-yellow-400 drop-shadow-[0_0_6px_rgba(255,215,0,0.8)]"
                        : index === 1
                        ? "text-gray-300 drop-shadow-[0_0_6px_rgba(192,192,192,0.8)]"
                        : index === 2
                        ? "text-orange-400 drop-shadow-[0_0_6px_rgba(205,127,50,0.8)]"
                        : "text-gray-500"
                    }
                  `}
                >
                  {index + 1}
                </div>

                {/* Main Info Column */}
                <div className="w-fit">
                  <div className="text-xs text-gray-400 numeric">
                  {team.id}
                  </div>
                  <div className="text-sm font-semibold">
                  {team.name}
                  </div>
                  <div className="text-xs text-gray-500 numeric">
                  Balance: {team.balance}
                  </div>
                </div>

                {/* Members (More Space) */}
                <div className="text-sm text-gray-400 truncate">
                  {team.members}
                </div>

                {/* Current Clue */}
                <div className="text-sm font-semibold text-cyan-400">
                  Clue {team.current_clue_no}
                </div>

                {/* Focus/Follow Button */}
                <Tooltip
                  label={
                    focusedTeamId === team.id
                      ? followedTeamId === team.id
                        ? "Stop tracking this team"
                        : "Continuously follow this team"
                      : "Center map on this team"
                  }
                  position="top"
                >
                  {focusedTeamId === team.id ? (
                    <button
                      onClick={() =>
                        followedTeamId === team.id
                          ? onFollow(null)
                          : onFollow(team.id)
                      }
                      className={`
                        text-xs
                        px-3 py-1
                        rounded-md
                        transition-all
                        border
                        ${
                          followedTeamId === team.id
                            ? "bg-purple-600/20 border-purple-400 text-purple-300 shadow-[0_0_12px_rgba(168,85,247,0.6)]"
                            : "border-purple-400/40 text-purple-300 hover:shadow-[0_0_8px_rgba(168,85,247,0.4)]"
                        }
                      `}
                    >
                      {followedTeamId === team.id ? "Unfollow" : "Follow"}
                    </button>
                  ) : (
                    <button
                      onClick={() => onFocus(team.id)}
                      className="
                        text-xs
                        px-3 py-1
                        rounded-md
                        bg-cyan-500/15
                        border border-cyan-400/30
                        text-cyan-300
                        hover:bg-cyan-400/25
                        transition-all
                      "
                    >
                      Focus
                    </button>
                  )}
                </Tooltip>

              </div>  
            </div>
          );
        })}
      </div>
    </div>
  );
}

