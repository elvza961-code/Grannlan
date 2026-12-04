import type { Tables, TablesUpdate, Views } from '@/types/database';
import { supabase } from '@/lib/supabase';
import { ApiError, unwrap } from './errors';
import { currentUserId } from './auth';

export type Profile = Tables<'profiles'>;
/** What other users can see about a person (no points or contact details). */
export type PublicProfile = Views<'public_profiles'>;

async function requireUserId(): Promise<string> {
  const id = await currentUserId();
  if (!id) throw new ApiError('not_authenticated');
  return id;
}

export async function getMyProfile(): Promise<Profile> {
  const id = await requireUserId();
  return unwrap(await supabase.from('profiles').select('*').eq('id', id).single());
}

export async function getPublicProfile(id: string): Promise<PublicProfile> {
  return unwrap(await supabase.from('public_profiles').select('*').eq('id', id).single());
}

/** Name, bio, avatar and language. Points and verification flags are server-controlled. */
export async function updateMyProfile(
  patch: Pick<TablesUpdate<'profiles'>, 'display_name' | 'bio' | 'avatar_url' | 'locale'>,
): Promise<Profile> {
  const id = await requireUserId();
  return unwrap(await supabase.from('profiles').update(patch).eq('id', id).select('*').single());
}

/** Exact home position (from a geocoded address). Only ever readable by the user. */
export async function setHomeLocation(lat: number, lng: number): Promise<void> {
  unwrap(await supabase.rpc('set_home_location', { p_lat: lat, p_lng: lng }));
}

/** Set once at sign-up; users must be 18 or older to list or borrow. */
export async function setBirthDate(isoDate: string): Promise<void> {
  unwrap(await supabase.rpc('set_birth_date', { p_birth_date: isoDate }));
}

/** What is still missing before the user can list or borrow. */
export function onboardingGaps(p: Profile, hasLocation: boolean) {
  return {
    verify: !(p.email_verified || p.phone_verified || p.bankid_verified),
    birthDate: p.birth_date === null,
    name: p.display_name.trim() === '',
    location: !hasLocation,
  };
}

export async function hasHomeLocation(): Promise<boolean> {
  const id = await requireUserId();
  const data = unwrap(
    await supabase.from('user_locations').select('user_id').eq('user_id', id).maybeSingle(),
  );
  return data !== null;
}

export async function blockUser(userId: string): Promise<void> {
  const me = await requireUserId();
  unwrap(await supabase.from('blocks').upsert({ blocker_id: me, blocked_id: userId }));
}

export async function unblockUser(userId: string): Promise<void> {
  const me = await requireUserId();
  unwrap(await supabase.from('blocks').delete().eq('blocker_id', me).eq('blocked_id', userId));
}

export { requireUserId };
