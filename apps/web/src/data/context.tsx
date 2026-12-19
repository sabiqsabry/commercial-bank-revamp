import { createContext, useContext, useSyncExternalStore } from 'react';
import type { Snapshot } from '../domain/models';
import type { BankingRepository } from './BankingRepository';

export const RepoContext = createContext<BankingRepository | null>(null);

export function useRepo(): BankingRepository {
  const repo = useContext(RepoContext);
  if (!repo) throw new Error('RepoContext missing');
  return repo;
}

export function useBank(): Snapshot {
  const repo = useRepo();
  return useSyncExternalStore(repo.subscribe, () => repo.getSnapshot());
}
