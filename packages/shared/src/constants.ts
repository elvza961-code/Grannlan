import catalog from '../../../design/points-catalog.json';

/** Points every new account starts with, so people can borrow before they have lent anything. */
export const STARTING_POINTS = catalog.startingPoints;

/** Hard upper limit for any search radius. Listings further away are never shown. */
export const MAX_DISTANCE_KM = 10;

/** Radius choices offered in the UI. `auto` picks the smallest one with enough items. */
export const RADIUS_OPTIONS_KM = [0.5, 1, 2, 5, 10] as const;

/** Auto radius: use the smallest option that shows at least this many items. */
export const AUTO_RADIUS_MIN_ITEMS = 20;

/** Supported UI languages, Swedish first. */
export const LOCALES = ['sv', 'en'] as const;
export type Locale = (typeof LOCALES)[number];
export const DEFAULT_LOCALE: Locale = 'sv';
