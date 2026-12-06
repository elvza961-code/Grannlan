import type { Locale } from '@grannlan/shared';
import type { Tables } from '@/types/database';
import { supabase } from '@/lib/supabase';
import { unwrap } from './errors';

export type ItemCategory = Tables<'item_categories'>;
export type ItemType = Tables<'item_types'>;

export interface Catalog {
  categories: ItemCategory[];
  types: ItemType[];
  typeBySlug: Map<string, ItemType>;
}

let cache: Promise<Catalog> | null = null;

/** The points catalog from the database (cached for the session; readable before sign-in). */
export function getCatalog(): Promise<Catalog> {
  cache ??= (async () => {
    const [categories, types] = await Promise.all([
      supabase.from('item_categories').select('*').order('sort'),
      supabase.from('item_types').select('*').order('points'),
    ]);
    const c = unwrap(categories);
    const t = unwrap(types);
    return { categories: c, types: t, typeBySlug: new Map(t.map((x) => [x.slug, x])) };
  })().catch((e: unknown) => {
    cache = null;
    throw e;
  });
  return cache;
}

export function localizedName(x: { name_sv: string; name_en: string }, locale: Locale): string {
  return locale === 'sv' ? x.name_sv : x.name_en;
}
