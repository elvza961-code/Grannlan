import { supabase } from '@/lib/supabase';
import { unwrap } from './errors';

/**
 * Passwordless sign-in: a 6-digit code by email or SMS. The same call signs up
 * new users (with a display name) and signs in existing ones. Starting points
 * are granted by the database when the code is verified.
 */
export async function sendEmailCode(email: string, displayName?: string) {
  return unwrap(
    await supabase.auth.signInWithOtp({
      email: email.trim().toLowerCase(),
      options: {
        shouldCreateUser: true,
        data: displayName ? { display_name: displayName.trim() } : undefined,
      },
    }),
  );
}

export async function verifyEmailCode(email: string, token: string) {
  return unwrap(
    await supabase.auth.verifyOtp({ email: email.trim().toLowerCase(), token, type: 'email' }),
  );
}

/** Phone in E.164 format, e.g. +46701234567. */
export async function sendSmsCode(phone: string, displayName?: string) {
  return unwrap(
    await supabase.auth.signInWithOtp({
      phone,
      options: {
        shouldCreateUser: true,
        data: displayName ? { display_name: displayName.trim() } : undefined,
      },
    }),
  );
}

export async function verifySmsCode(phone: string, token: string) {
  return unwrap(await supabase.auth.verifyOtp({ phone, token, type: 'sms' }));
}

export async function signOut() {
  const { error } = await supabase.auth.signOut();
  if (error) throw error;
}

export async function currentUserId(): Promise<string | null> {
  const { data } = await supabase.auth.getSession();
  return data.session?.user.id ?? null;
}
