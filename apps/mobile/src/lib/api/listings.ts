import type { Enums, FunctionReturns, Tables, TablesUpdate } from '@/types/database';
import { supabase } from '@/lib/supabase';
import { unwrap } from './errors';
import { requireUserId } from './profile';

export type Listing = Tables<'listings'>;
export type SearchResult = FunctionReturns<'search_listings'>[number];
export type ListingDetail = FunctionReturns<'get_listing'>[number];
export type ItemCondition = Enums<'item_condition'>;

export const PHOTO_BUCKET = 'listing-photos';

export interface SearchFilters {
  query?: string;
  itemType?: string;
  category?: string;
  /** ISO dates (YYYY-MM-DD), inclusive. */
  from?: string;
  to?: string;
  /** Omit for auto radius. Clamped server-side to MAX_DISTANCE_KM. */
  maxKm?: number;
  limit?: number;
  offset?: number;
}

/** Listings near the signed-in user's home. Throws `location_required` if no home is set. */
export async function searchListings(f: SearchFilters = {}): Promise<SearchResult[]> {
  return unwrap(
    await supabase.rpc('search_listings', {
      p_query: f.query || undefined,
      p_item_type: f.itemType,
      p_category: f.category,
      p_from: f.from,
      p_to: f.to,
      p_max_km: f.maxKm,
      p_limit: f.limit,
      p_offset: f.offset,
    }),
  );
}

/** Detail view; null if the listing is gone, too far away or hidden by a block. */
export async function getListing(id: string): Promise<ListingDetail | null> {
  const rows = unwrap(await supabase.rpc('get_listing', { p_listing: id }));
  return rows[0] ?? null;
}

export async function getMyListings(): Promise<Listing[]> {
  const me = await requireUserId();
  return unwrap(
    await supabase
      .from('listings')
      .select('*')
      .eq('owner_id', me)
      .neq('status', 'removed')
      .order('created_at', { ascending: false }),
  );
}

/** Booked [start, end] ranges, to disable dates in the picker. */
export async function getBookedRanges(listingId: string) {
  return unwrap(await supabase.rpc('listing_booked_ranges', { p_listing: listingId }));
}

export function photoUrl(path: string): string {
  return supabase.storage.from(PHOTO_BUCKET).getPublicUrl(path).data.publicUrl;
}

export interface NewListing {
  itemType: string;
  title: string;
  description?: string;
  condition: ItemCondition;
  /** Owner's estimate in SEK, shown to borrowers. Required, no upper limit. */
  estimatedValueSek: number;
  availableFrom: string;
  availableTo: string;
  /** Local image URIs (from expo-image-picker), already resized and EXIF-stripped. */
  photoUris: string[];
}

function newId(): string {
  return globalThis.crypto.randomUUID();
}

async function uploadPhoto(
  ownerId: string,
  listingId: string,
  uri: string,
  index: number,
): Promise<string> {
  const res = await fetch(uri);
  const body = await res.arrayBuffer();
  const contentType = res.headers.get('content-type') ?? 'image/jpeg';
  const ext = contentType.includes('png') ? 'png' : contentType.includes('webp') ? 'webp' : 'jpg';
  const path = `${ownerId}/${listingId}/${Date.now()}-${index}.${ext}`;
  unwrap(
    await supabase.storage.from(PHOTO_BUCKET).upload(path, body, { contentType, upsert: false }),
  );
  return path;
}

/**
 * Uploads photos, then creates the listing. The price is set by the database
 * from the item type; it is never sent from the app.
 */
export async function createListing(input: NewListing): Promise<Listing> {
  const me = await requireUserId();
  const id = newId();
  const photo_paths = await Promise.all(
    input.photoUris.map((uri, i) => uploadPhoto(me, id, uri, i)),
  );
  try {
    return await insertListing(me, id, input, photo_paths);
  } catch (e) {
    // Don't leave orphan photos behind when the insert is rejected.
    await supabase.storage.from(PHOTO_BUCKET).remove(photo_paths);
    throw e;
  }
}

async function insertListing(
  me: string,
  id: string,
  input: NewListing,
  photo_paths: string[],
): Promise<Listing> {
  return unwrap(
    await supabase
      .from('listings')
      .insert({
        id,
        owner_id: me,
        item_type: input.itemType,
        title: input.title.trim(),
        description: input.description?.trim() ?? '',
        condition: input.condition,
        estimated_value_sek: Math.round(input.estimatedValueSek),
        photo_paths,
        available_from: input.availableFrom,
        available_to: input.availableTo,
        // points_cost is filled in by the database trigger.
        points_cost: undefined as unknown as number,
      })
      .select('*')
      .single(),
  );
}

export type ListingPatch = Pick<
  TablesUpdate<'listings'>,
  | 'item_type'
  | 'title'
  | 'description'
  | 'condition'
  | 'available_from'
  | 'available_to'
  | 'photo_paths'
>;

export async function updateListing(id: string, patch: ListingPatch): Promise<Listing> {
  return unwrap(await supabase.from('listings').update(patch).eq('id', id).select('*').single());
}

/** Paused listings are hidden from search; removed ones are gone (blocked while on loan). */
export async function setListingStatus(
  id: string,
  status: Enums<'listing_status'>,
): Promise<Listing> {
  return unwrap(
    await supabase.from('listings').update({ status }).eq('id', id).select('*').single(),
  );
}
