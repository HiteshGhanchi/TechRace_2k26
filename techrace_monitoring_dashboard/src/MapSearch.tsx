import { useMemo, useState } from "react";
import type { Team } from "./types";

interface Props {
  teams: Record<string, Team>;
  onSearchFocus: (teamId: string) => void;
}

export default function MapSearch({ teams, onSearchFocus }: Props) {
  const [search, setSearch] = useState("");
  const [open, setOpen] = useState(false);

  const filteredTeams = useMemo(() => {
		if (!search) return [];

		return Object.entries(teams)
			.filter(([id, team]) =>
				id.toLowerCase().includes(search.toLowerCase()) ||
				team.name?.toLowerCase().includes(search.toLowerCase()) ||
				team.members?.toLowerCase().includes(search.toLowerCase())
			)
			.slice(0, 6);
	}, [search, teams]);


  const handleSelect = (teamId: string) => {
    onSearchFocus(teamId);
    setSearch("");
    setOpen(false);
  };

  return (
    <div className="absolute top-4 left-4 w-80 z-[1000]">

      <input
        value={search}
        onFocus={() => setOpen(true)}
        onChange={(e) => setSearch(e.target.value)}
        placeholder="Search team..."
        className="
          w-full
          bg-[#0F1A2B]/90
          backdrop-blur-md
          border border-cyan-500/20
          rounded-md
          px-4 py-2
          text-sm
          text-white
          placeholder-gray-500
          focus:outline-none
          focus:border-cyan-400
          focus:shadow-[0_0_12px_rgba(0,224,255,0.4)]
          transition-all
        "
      />

      {open && filteredTeams.length > 0 && (
        <div className="
          bg-[#0F1A2B]/95
          backdrop-blur-md
          border border-cyan-500/20
          rounded-md
          shadow-[0_0_20px_rgba(0,224,255,0.15)]
          overflow-x-hidden
        ">
          {filteredTeams.map(([id, team]) => (
            <div
              key={id}
              onClick={() => handleSelect(id)}
              className="
                px-4 py-2
                text-sm
                hover:bg-cyan-500/10
                cursor-pointer
                transition
              "
            >
              <span className="text-cyan-400 font-medium pr-2">
                {team.name}
              </span>
							<span className="text-gray-400 text-xs">
								{team.members}
							</span>
              <span className="text-gray-400 ml-2 text-xs">
                ({id})
              </span>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}
