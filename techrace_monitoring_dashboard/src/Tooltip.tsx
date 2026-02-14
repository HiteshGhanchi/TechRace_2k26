import React from "react";

interface Props {
  label: string;
  position?: "top" | "bottom" | "left" | "right";
	classname?: string,
  children: React.ReactNode;
}

export default function Tooltip({
  label,
  position = "top",
	classname,
  children,
}: Props) {
  const positionClasses = {
    top: "bottom-full mb-2 left-1/2 -translate-x-1/2",
    bottom: "top-full mt-2 left-1/2 -translate-x-1/2",
    left: "right-full mr-3 top-1/2 -translate-y-1/2",
    right: "left-full ml-3 top-1/2 -translate-y-1/2",
  };

  return (
    <div className="relative group inline-block">
      {children}

      <div
        className={`
          absolute
          ${positionClasses[position]}
          px-3 py-1.5
          text-xs
          rounded-md
          bg-[#0F1A2B]
          border border-cyan-500/20
          text-cyan-300
          whitespace-nowrap
          opacity-0
          group-hover:opacity-100
          transition-all
          shadow-[0_0_15px_rgba(0,224,255,0.15)]
          pointer-events-none
          z-[2000]
					${classname}
        `}
      >
        {label}
      </div>
    </div>
  );
}
