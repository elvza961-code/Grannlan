/** Points every new account starts with, so people can borrow before they have lent anything. */
export const STARTING_POINTS = 10;

/** Neighbors only: listings further away than this are never shown. */
export const MAX_DISTANCE_KM = 5;

/** Default search radius when the user has not picked one. */
export const DEFAULT_DISTANCE_KM = 2;

/** Supported UI languages, Swedish first. */
export const LOCALES = ['sv', 'en'] as const;
export type Locale = (typeof LOCALES)[number];
export const DEFAULT_LOCALE: Locale = 'sv';
