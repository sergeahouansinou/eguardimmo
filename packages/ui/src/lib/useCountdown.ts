"use client";

import { useEffect, useState } from "react";

// Un compteur à zéro ne lit pas l'heure : Next refuse Date.now() pendant le prérendu.
function clockFor(seconds: number): number {
  return seconds > 0 ? Date.now() : 0;
}

export function useCountdown(initialSeconds: number): number {
  const [target, setTarget] = useState<{ initial: number; endsAt: number }>(() => ({
    initial: initialSeconds,
    endsAt: clockFor(initialSeconds) + Math.max(0, initialSeconds) * 1000,
  }));
  const [now, setNow] = useState(() => clockFor(initialSeconds));

  if (target.initial !== initialSeconds) {
    setTarget({ initial: initialSeconds, endsAt: Date.now() + initialSeconds * 1000 });
    setNow(Date.now());
  }

  useEffect(() => {
    if (target.endsAt <= Date.now()) return;
    const timer = setInterval(() => {
      setNow(Date.now());
    }, 1000);
    return () => { clearInterval(timer); };
  }, [target]);

  return Math.max(0, Math.ceil((target.endsAt - now) / 1000));
}
