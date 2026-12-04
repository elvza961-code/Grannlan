/**
 * Point economy rules (agreed 2026-12-04, from the 24-month simulation in the research report).
 * The database is the authority and must use the same values; these mirror it for UI and tests.
 */

/** Monthly top-up: users below the floor get up to TOPUP_AMOUNT points, never above the floor. */
export const TOPUP_FLOOR = 6;
export const TOPUP_AMOUNT = 3;

/**
 * Listing bonus: +3 points for each of a user's first 3 listings, paid when that listing
 * completes its first loan (not at creation), at most once per listing.
 */
export const LISTING_BONUS_POINTS = 3;
export const LISTING_BONUS_COUNT = 3;

/** No user's balance (available + held) can exceed this. */
export const MAX_BALANCE = 100;

/** Points a monthly top-up grants to a user with this balance (available + held). */
export function monthlyTopUp(balance: number): number {
  if (balance >= TOPUP_FLOOR) return 0;
  return Math.min(TOPUP_AMOUNT, TOPUP_FLOOR - balance);
}

/** Bonus when a listing completes its first loan, given that `nthListing` (1-based) listing bonuses would then have been earned by the user. */
export function listingBonus(nthListing: number): number {
  return nthListing >= 1 && nthListing <= LISTING_BONUS_COUNT ? LISTING_BONUS_POINTS : 0;
}

/** How many of `amount` points can be credited without exceeding MAX_BALANCE. */
export function creditableAmount(balance: number, amount: number): number {
  return Math.max(0, Math.min(amount, MAX_BALANCE - balance));
}
