import { useEffect, useState } from "react";

interface Props {
  onComplete: () => void;
}

export default function LoadingScreen({ onComplete }: Props) {
  const [progress, setProgress] = useState(0);

  useEffect(() => {
    const interval = setInterval(() => {
      setProgress((prev) => {
        if (prev >= 100) {
          clearInterval(interval);
          setTimeout(onComplete, 300);
          return 100;
        }
        return prev + 4;
      });
    }, 50);

    return () => clearInterval(interval);
  }, []);

  return (
    <div className="h-screen flex flex-col items-center justify-center bg-[#0A1425]">

      <h1 className="text-4xl font-bold mb-6">
        TECHRACE 2k26
      </h1>

      <div className="techrace-loader">
        <div
          className="techrace-loader-fill"
          style={{ width: `${progress}%` }}
        />
      </div>

    </div>
  );
}
