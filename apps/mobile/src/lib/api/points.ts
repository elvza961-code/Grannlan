import type { Tables } from '@/types/database';
import { supabase } from '@/lib/supabase';
import { unwrap } from './errors';
import { getMyProfile } from './profile';

export type PointTransaction = Tables<'point_transactions'>;

export interface PointsBalance {
  /** Points the user can spend now. */
  available: number;
  /** Points reserved for accepted loans where the user borrows. */
  held: number;
}

export async function getMyPoints(): Promise<PointsBalance> {
  const p = await getMyProfile();
  return { available: p.points_available, held: p.points_held };
}

/** Newest first. Each row has the balance after it, for the history screen. */
export async function getMyLedger(limit = 50, before?: string): Promise<PointTransaction[]> {
  let q = supabase
    .from('point_transactions')
    .select('*')
    .order('created_at', { ascending: false })
    .limit(limit);
  if (before) q = q.lt('created_at', before);
  return unwrap(await q);
}
