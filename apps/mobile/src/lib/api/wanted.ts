import type { FunctionReturns, Tables } from '@/types/database';
import { supabase } from '@/lib/supabase';
import { unwrap } from './errors';
import { requireUserId } from './profile';

/** "Looking for" posts, shown to neighbors as "Efterfrågas nära dig". */
export type WantedPost = Tables<'wanted_posts'>;
export type WantedResult = FunctionReturns<'search_wanted'>[number];

export async function searchWanted(f: { query?: string; category?: string; maxKm?: number } = {}) {
  return unwrap(
    await supabase.rpc('search_wanted', {
      p_query: f.query || undefined,
      p_category: f.category,
      p_max_km: f.maxKm,
    }),
  );
}

/** Most wanted item types nearby, for the strip and the create-listing nudge. */
export async function getWantedSummary(limit = 10) {
  return unwrap(await supabase.rpc('wanted_summary', { p_limit: limit }));
}

export async function getMyWantedPosts(): Promise<WantedPost[]> {
  const me = await requireUserId();
  return unwrap(
    await supabase
      .from('wanted_posts')
      .select('*')
      .eq('user_id', me)
      .order('created_at', { ascending: false }),
  );
}

export async function createWantedPost(input: {
  title: string;
  description?: string;
  itemType?: string;
  neededFrom?: string;
  neededTo?: string;
}): Promise<WantedPost> {
  const me = await requireUserId();
  return unwrap(
    await supabase
      .from('wanted_posts')
      .insert({
        user_id: me,
        title: input.title.trim(),
        description: input.description?.trim() ?? '',
        item_type: input.itemType ?? null,
        needed_from: input.neededFrom ?? null,
        needed_to: input.neededTo ?? null,
      })
      .select('*')
      .single(),
  );
}

export async function fulfillWantedPost(postId: string, listingId?: string): Promise<WantedPost> {
  return unwrap(await supabase.rpc('fulfill_wanted', { p_post: postId, p_listing: listingId }));
}

export async function closeWantedPost(postId: string): Promise<WantedPost> {
  return unwrap(
    await supabase
      .from('wanted_posts')
      .update({ status: 'closed' })
      .eq('id', postId)
      .select('*')
      .single(),
  );
}
