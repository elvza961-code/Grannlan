import { DEFAULT_LOCALE, type Locale } from '@grannlan/shared';

const sv = {
  appName: 'GrannLån',
  tagline: 'Låna av grannen, betala med poäng.',
  startingPoints: (n: number) => `Du får ${n} poäng när du registrerar dig.`,
  maxDistance: (km: number) => `Bara grannar inom ${km} km.`,
};

const en: typeof sv = {
  appName: 'GrannLån',
  tagline: 'Borrow from your neighbors, pay with points.',
  startingPoints: (n: number) => `You get ${n} points when you sign up.`,
  maxDistance: (km: number) => `Only neighbors within ${km} km.`,
};

const dictionaries: Record<Locale, typeof sv> = { sv, en };

/** Minimal typed i18n. Swap for a library (e.g. i18next) when strings grow. */
export function t(locale: Locale = DEFAULT_LOCALE) {
  return dictionaries[locale];
}
