import { useEffect, useState } from 'react';

const seen = new Set<string>();

/** A short skeleton the first time a data surface is opened, standing in for the first fetch. */
export function useFirstLoad(key: string) {
  const [ready, setReady] = useState(() => seen.has(key));
  useEffect(() => {
    if (ready) return;
    const t = setTimeout(() => {
      seen.add(key);
      setReady(true);
    }, 350);
    return () => clearTimeout(t);
  }, [key, ready]);
  return ready;
}
