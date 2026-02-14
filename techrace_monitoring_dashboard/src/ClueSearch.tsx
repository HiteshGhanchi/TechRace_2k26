import { useState, useRef, useEffect, useLayoutEffect } from "react";
import { createPortal } from "react-dom";

interface Clue {
  cid: string;
  clue: string;
  location?: { lat: number; long: number } | null;
}

interface Props {
  clues?: Clue[];
  onSelect?: (cid: string) => void;
}

export default function ClueSearch({ clues = [], onSelect }: Props) {
  const [q, setQ] = useState("");
  const [activeIndex, setActiveIndex] = useState<number>(-1);
  const [focused, setFocused] = useState(false);
  const containerRef = useRef<HTMLDivElement>(null);
  const inputRef = useRef<HTMLInputElement>(null);
  const blurTimeoutRef = useRef<ReturnType<typeof setTimeout> | null>(null);
  const dropdownRef = useRef<HTMLDivElement>(null);
  const [dropdownRect, setDropdownRect] = useState<{
    top: number;
    left: number;
    width: number;
  } | null>(null);

  const filtered = clues.filter(
    (c) =>
      c.cid?.toLowerCase().includes(q.toLowerCase()) ||
      c.clue?.toLowerCase().includes(q.toLowerCase())
  );
  const results =
    q.trim().length > 0
      ? filtered.slice(0, 8)
      : focused
        ? clues.slice(0, 8)
        : [];

  // Auto focus when component mounts
  useEffect(() => {
    inputRef.current?.focus();
  }, []);

  // Measure dropdown position when results are shown (for portal)
  useLayoutEffect(() => {
    if (results.length === 0) {
      setDropdownRect(null);
      return;
    }
    const el = containerRef.current;
    if (!el) return;
    const rect = el.getBoundingClientRect();
    setDropdownRect({
      top: rect.bottom + 4,
      left: rect.left,
      width: rect.width,
    });
  }, [results.length]);

  // Close dropdown on outside click and clear focus
  useEffect(() => {
    function handleClickOutside(event: MouseEvent) {
      const target = event.target as Node;
      const inContainer = containerRef.current?.contains(target);
      const inDropdown = dropdownRef.current?.contains(target);
      if (!inContainer && !inDropdown) {
        setActiveIndex(-1);
        setFocused(false);
      }
    }

    document.addEventListener("mousedown", handleClickOutside);
    return () => document.removeEventListener("mousedown", handleClickOutside);
  }, []);

  useEffect(() => {
    return () => {
      if (blurTimeoutRef.current) clearTimeout(blurTimeoutRef.current);
    };
  }, []);

  // Keyboard navigation
  function handleKeyDown(e: React.KeyboardEvent<HTMLInputElement>) {
    if (e.key === "ArrowDown") {
      e.preventDefault();
      setActiveIndex((prev) =>
        prev < results.length - 1 ? prev + 1 : 0
      );
    }

    if (e.key === "ArrowUp") {
      e.preventDefault();
      setActiveIndex((prev) =>
        prev > 0 ? prev - 1 : results.length - 1
      );
    }

    if (e.key === "Enter") {
      if (activeIndex >= 0 && results[activeIndex]) {
        selectClue(results[activeIndex].cid);
      }
    }

    if (e.key === "Escape") {
      setQ("");
      setActiveIndex(-1);
    }
  }

  function selectClue(cid: string) {
    onSelect?.(cid);
    setQ("");
    setActiveIndex(-1);
    setFocused(false);
  }

  function highlightMatch(text: string) {
    if (!q.trim()) return text;
    const index = text.toLowerCase().indexOf(q.toLowerCase());
    if (index === -1) return text;

    return (
      <>
        {text.substring(0, index)}
        <span className="text-cyan-300 font-semibold">
          {text.substring(index, index + q.length)}
        </span>
        {text.substring(index + q.length)}
      </>
    );
  }

  return (
    <div
      ref={containerRef}
      className="absolute top-4 right-4 w-80 z-[2000]"
    >
      <input
        ref={inputRef}
        value={q}
        onChange={(e) => {
          setQ(e.target.value);
          setActiveIndex(-1);
        }}
        onFocus={() => {
          if (blurTimeoutRef.current) {
            clearTimeout(blurTimeoutRef.current);
            blurTimeoutRef.current = null;
          }
          setFocused(true);
        }}
        onBlur={() => {
          blurTimeoutRef.current = setTimeout(() => setFocused(false), 200);
        }}
        onKeyDown={handleKeyDown}
        placeholder="Search clues (id or text)..."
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

      {dropdownRect &&
        createPortal(
          <div
            ref={dropdownRef}
            className="bg-[#07121a] border border-cyan-500/10 rounded shadow-lg max-h-56 overflow-auto text-sm z-[2200]"
            style={{
              position: "fixed",
              top: dropdownRect.top,
              left: dropdownRect.left,
              width: dropdownRect.width,
            }}
            onWheel={(e) => e.stopPropagation()}
          >
            {results.map((c, index) => (
              <div
                key={c.cid}
                role="option"
                aria-selected={index === activeIndex}
                onMouseDown={(e) => {
                  e.preventDefault();
                  selectClue(c.cid);
                }}
                className={`
                  px-3 py-2 cursor-pointer transition
                  ${
                    index === activeIndex
                      ? "bg-cyan-500/10"
                      : "hover:bg-cyan-500/6"
                  }
                `}
              >
                <div className="text-xs text-gray-300 font-semibold">
                  {highlightMatch(c.cid)}
                </div>
                <div className="text-xs text-gray-400 truncate">
                  {highlightMatch(c.clue)}
                </div>
              </div>
            ))}
          </div>,
          document.body
        )}
    </div>
  );
}
