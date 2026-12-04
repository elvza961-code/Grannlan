import { useCallback, useEffect, useRef, useState } from 'react';
import { ApiError } from '@/lib/api/errors';

export interface QueryState<T> {
  data: T | undefined;
  error: ApiError | undefined;
  loading: boolean;
  refresh: () => Promise<void>;
}

function asApiError(e: unknown): ApiError {
  return e instanceof ApiError ? e : new ApiError('unknown', undefined, e);
}

/**
 * Loads data with loading/error state. Re-runs when `deps` change.
 * Small on purpose; swap for TanStack Query if caching needs grow.
 */
export function useQuery<T>(fn: () => Promise<T>, deps: readonly unknown[] = []): QueryState<T> {
  const [data, setData] = useState<T>();
  const [error, setError] = useState<ApiError>();
  const [loading, setLoading] = useState(true);
  const fnRef = useRef(fn);
  const run = useRef(0);

  useEffect(() => {
    fnRef.current = fn;
  });

  // Only sets state after the promise settles, so it is safe to call from effects.
  const load = useCallback(async () => {
    const id = ++run.current;
    try {
      const result = await fnRef.current();
      if (id === run.current) {
        setData(result);
        setError(undefined);
      }
    } catch (e) {
      if (id === run.current) setError(asApiError(e));
    } finally {
      if (id === run.current) setLoading(false);
    }
  }, []);

  const refresh = useCallback(async () => {
    setLoading(true);
    await load();
  }, [load]);

  useEffect(() => {
    void load();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, deps);

  return { data, error, loading, refresh };
}

/** Runs an action (e.g. acceptLoan) with pending/error state; ignores taps while pending. */
export function useMutation<A extends unknown[], T>(fn: (...args: A) => Promise<T>) {
  const [pending, setPending] = useState(false);
  const [error, setError] = useState<ApiError>();
  const busy = useRef(false);

  const mutate = useCallback(
    async (...args: A): Promise<T | undefined> => {
      if (busy.current) return undefined;
      busy.current = true;
      setPending(true);
      setError(undefined);
      try {
        return await fn(...args);
      } catch (e) {
        setError(asApiError(e));
        return undefined;
      } finally {
        busy.current = false;
        setPending(false);
      }
    },
    [fn],
  );

  return { mutate, pending, error };
}
