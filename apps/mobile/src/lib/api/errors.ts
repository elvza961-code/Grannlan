import type { Locale } from '@grannlan/shared';

/**
 * Stable error codes raised by the database RPCs (see supabase/README.md).
 * The app shows `message(locale)`; unknown errors fall back to a generic text.
 */
export const API_ERROR_CODES = [
  'not_authenticated',
  'verification_required',
  'location_required',
  'insufficient_points',
  'too_far_away',
  'cannot_borrow_own_item',
  'listing_not_available',
  'outside_availability',
  'dates_taken',
  'invalid_dates',
  'start_in_past',
  'request_already_pending',
  'request_expired',
  'invalid_status',
  'only_lender',
  'only_borrower',
  'loan_not_found',
  'objection_window_closed',
  'reason_required',
  'points_cost_mismatch',
  'listing_has_active_loan',
  'invalid_photo_path',
  'unknown_item_type',
  'open_dispute',
  'too_many_open_posts',
  'post_not_found',
  'birth_date_already_set',
  'invalid_birth_date',
] as const;
export type ApiErrorCode = (typeof API_ERROR_CODES)[number] | 'unknown';

const messages: Record<ApiErrorCode, { sv: string; en: string }> = {
  not_authenticated: { sv: 'Du behöver logga in.', en: 'Please sign in.' },
  verification_required: {
    sv: 'Verifiera din e-post eller ditt telefonnummer och ange ditt födelsedatum (18+) först.',
    en: 'Verify your email or phone number and enter your birth date (18+) first.',
  },
  location_required: { sv: 'Ange din hemadress först.', en: 'Set your home address first.' },
  insufficient_points: {
    sv: 'Du har inte tillräckligt med poäng.',
    en: "You don't have enough points.",
  },
  too_far_away: { sv: 'Saken finns för långt bort.', en: 'This item is too far away.' },
  cannot_borrow_own_item: {
    sv: 'Du kan inte låna din egen sak.',
    en: "You can't borrow your own item.",
  },
  listing_not_available: {
    sv: 'Saken går inte att låna just nu.',
    en: 'This item is not available.',
  },
  outside_availability: {
    sv: 'Datumen ligger utanför när saken går att låna.',
    en: 'Those dates are outside when the item is available.',
  },
  dates_taken: {
    sv: 'Saken är redan utlånad de datumen.',
    en: 'The item is already booked for those dates.',
  },
  invalid_dates: {
    sv: 'Slutdatum måste vara efter startdatum.',
    en: 'End date must be after start date.',
  },
  start_in_past: {
    sv: 'Startdatum kan inte vara bakåt i tiden.',
    en: "Start date can't be in the past.",
  },
  request_already_pending: {
    sv: 'Du har redan en förfrågan för de datumen.',
    en: 'You already have a request for those dates.',
  },
  request_expired: { sv: 'Förfrågan har gått ut.', en: 'The request has expired.' },
  invalid_status: {
    sv: 'Lånet har redan ändrats. Uppdatera och försök igen.',
    en: 'The loan has changed. Refresh and try again.',
  },
  only_lender: { sv: 'Bara utlånaren kan göra det.', en: 'Only the lender can do that.' },
  only_borrower: { sv: 'Bara låntagaren kan göra det.', en: 'Only the borrower can do that.' },
  loan_not_found: { sv: 'Lånet hittades inte.', en: 'Loan not found.' },
  objection_window_closed: {
    sv: 'Det har gått mer än 48 timmar, så det går inte att invända längre.',
    en: 'More than 48 hours have passed, so you can no longer object.',
  },
  reason_required: { sv: 'Skriv en anledning.', en: 'Please give a reason.' },
  points_cost_mismatch: {
    sv: 'Priset kommer från poänglistan.',
    en: 'The price comes from the points catalog.',
  },
  listing_has_active_loan: {
    sv: 'Saken är utlånad. Du kan pausa den men inte ta bort den.',
    en: 'The item is on loan. You can pause it but not remove it.',
  },
  invalid_photo_path: { sv: 'Bilduppladdningen misslyckades.', en: 'Photo upload failed.' },
  unknown_item_type: { sv: 'Välj en typ av sak.', en: 'Choose an item type.' },
  open_dispute: {
    sv: 'Du har en pågående tvist. Du kan låna igen när den är avgjord.',
    en: 'You have an open dispute. You can borrow again once it is resolved.',
  },
  too_many_open_posts: {
    sv: 'Du kan ha högst 5 efterfrågningar öppna samtidigt.',
    en: 'You can have at most 5 open requests at a time.',
  },
  post_not_found: { sv: 'Efterfrågan hittades inte.', en: 'Post not found.' },
  birth_date_already_set: {
    sv: 'Födelsedatumet är redan sparat. Kontakta supporten för att ändra det.',
    en: 'Your birth date is already saved. Contact support to change it.',
  },
  invalid_birth_date: { sv: 'Ange ett giltigt födelsedatum.', en: 'Enter a valid birth date.' },
  unknown: { sv: 'Något gick fel. Försök igen.', en: 'Something went wrong. Please try again.' },
};

export class ApiError extends Error {
  constructor(
    readonly code: ApiErrorCode,
    readonly detail?: Record<string, unknown>,
    cause?: unknown,
  ) {
    super(code, { cause });
    this.name = 'ApiError';
  }

  translate(locale: Locale): string {
    const available = this.detail?.available;
    const cost = this.detail?.cost;
    if (
      this.code === 'insufficient_points' &&
      typeof available === 'number' &&
      typeof cost === 'number'
    ) {
      return locale === 'sv'
        ? `Du har ${available} poäng. Den här kostar ${cost}.`
        : `You have ${available} points. This costs ${cost}.`;
    }
    return messages[this.code][locale];
  }
}

/** Converts a Supabase/PostgREST error into an ApiError with a known code. */
export function toApiError(
  error: { message?: string; details?: string | null } | null | undefined,
): ApiError {
  const code = (API_ERROR_CODES as readonly string[]).includes(error?.message ?? '')
    ? (error?.message as ApiErrorCode)
    : 'unknown';
  let detail: Record<string, unknown> | undefined;
  try {
    detail = error?.details ? (JSON.parse(error.details) as Record<string, unknown>) : undefined;
  } catch {
    detail = undefined;
  }
  return new ApiError(code, detail, error);
}

/** Unwraps a Supabase response, throwing an ApiError on failure. */
export function unwrap<T>(res: {
  data: T | null;
  error: { message?: string; details?: string | null } | null;
}): T {
  if (res.error) throw toApiError(res.error);
  return res.data as T;
}
