/** @type {import('tailwindcss').Config} */
export default {
  content: [
    "./index.html",
    "./src/**/*.{js,ts,jsx,tsx}",
  ],
  theme: {
    extend: {
      colors: {
        trBg: "var(--tr-bg-primary)",
        trCard: "var(--tr-card-bg)",
        trAccent: "var(--tr-accent)",
        trAccentSoft: "var(--tr-accent-soft)",
        trText: "var(--tr-text-primary)",
        trMuted: "var(--tr-text-secondary)",
        trSuccess: "var(--tr-success)",
      },
      boxShadow: {
        trGlow: "0 0 15px rgba(0, 207, 255, 0.35)",
        trSoft: "0 0 25px rgba(0, 207, 255, 0.15)",
      }
    },
  },
  plugins: [],
}

