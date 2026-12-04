/**
 * GrannLån design tokens v1.
 * Plain values, no dependencies: usable from React Native (StyleSheet), Expo web and any web CSS.
 * Fonts: load "SpaceGrotesk_600SemiBold", "SpaceGrotesk_700Bold", "Inter_400Regular",
 * "Inter_500Medium", "Inter_600SemiBold", "Inter_700Bold" with @expo-google-fonts/space-grotesk and @expo-google-fonts/inter.
 */

export const palette = {
  sand50: '#FBFAF7',
  sand100: '#F6F5F0',
  sand200: '#E9E7E0',
  sand300: '#E3E1DA',
  sand400: '#D5D2C8',
  sand500: '#E8E4D8',
  ink900: '#17211C',
  ink600: '#5B6660',
  white: '#FFFFFF',
  forest700: '#155236',
  forest600: '#1E6B47',
  forest100: '#E3F0E8',
  amber500: '#F4B740',
  amber100: '#FDF1D6',
  amber900: '#5A3D00',
  amber800: '#6B4A00',
  blue600: '#2D5BD7',
  blue800: '#1F45A8',
  blue100: '#E6ECFB',
  red700: '#B3261E',
  red900: '#8C1D17',
  red100: '#FBE7E5',
} as const;

export const lightColors = {
  bg: palette.sand100,
  surface: palette.white,
  surfaceSunken: palette.sand200,
  placeholder: palette.sand500,
  border: palette.sand300,
  borderStrong: palette.sand400,
  text: palette.ink900,
  textMuted: palette.ink600,
  textOnPrimary: palette.white,
  primary: palette.forest600,
  primaryPressed: palette.forest700,
  primarySoft: palette.forest100,
  onPrimarySoft: palette.forest700,
  points: palette.amber500,
  pointsSoft: palette.amber100,
  onPointsSoft: palette.amber900,
  info: palette.blue600,
  danger: palette.red700,
  overlay: 'rgba(23,33,28,0.45)',
  status: {
    available: {
      bg: palette.forest100,
      fg: palette.forest700,
      label: { sv: 'Tillgänglig', en: 'Available' },
    },
    requested: {
      bg: palette.amber100,
      fg: palette.amber800,
      label: { sv: 'Väntar', en: 'Requested' },
    },
    accepted: {
      bg: palette.forest100,
      fg: palette.forest700,
      label: { sv: 'Godkänd', en: 'Accepted' },
    },
    active: {
      bg: palette.blue100,
      fg: palette.blue800,
      label: { sv: 'Utlånad', en: 'On loan' },
    },
    completed: {
      bg: palette.sand200,
      fg: palette.ink900,
      label: { sv: 'Klar', en: 'Completed' },
    },
    declined: {
      bg: palette.red100,
      fg: palette.red900,
      label: { sv: 'Nekad', en: 'Declined' },
    },
    cancelled: {
      bg: palette.sand200,
      fg: palette.ink600,
      label: { sv: 'Avbruten', en: 'Cancelled' },
    },
    returnPending: {
      bg: palette.amber100,
      fg: palette.amber800,
      label: { sv: 'Väntar på bekräftelse', en: 'Return pending' },
    },
    disputed: {
      bg: palette.red100,
      fg: palette.red900,
      label: { sv: 'Tvist', en: 'Disputed' },
    },
    expired: {
      bg: palette.sand200,
      fg: palette.ink900,
      label: { sv: 'Utgången', en: 'Expired' },
    },
    lost: {
      bg: palette.red100,
      fg: palette.red900,
      label: { sv: 'Förlorad', en: 'Lost' },
    },
    overdue: {
      bg: palette.red100,
      fg: palette.red900,
      label: { sv: 'Försenad', en: 'Overdue' },
    },
  },
} as const;

export const darkPalette = {
  bg: '#0F1512',
  surface: '#18201C',
  surfaceSunken: '#222B26',
  placeholder: '#2A332E',
  border: '#2C3631',
  borderStrong: '#3A4540',
  text: '#ECEFEA',
  textMuted: '#A3ADA7',
  primary: '#4FB283',
  primaryPressed: '#7FCFA6',
  primarySoft: '#1C3A2B',
  onPrimarySoft: '#9ED9B9',
  pointsSoft: '#3A2F14',
  onPointsSoft: '#F7CF7A',
  infoSoft: '#1D2A4A',
  onInfoSoft: '#A9C0F5',
  dangerSoft: '#3D1C1A',
  onDangerSoft: '#F2A39D',
} as const;

export const darkColors = {
  bg: darkPalette.bg,
  surface: darkPalette.surface,
  surfaceSunken: darkPalette.surfaceSunken,
  placeholder: darkPalette.placeholder,
  border: darkPalette.border,
  borderStrong: darkPalette.borderStrong,
  text: darkPalette.text,
  textMuted: darkPalette.textMuted,
  textOnPrimary: darkPalette.bg,
  primary: darkPalette.primary,
  primaryPressed: darkPalette.primaryPressed,
  primarySoft: darkPalette.primarySoft,
  onPrimarySoft: darkPalette.onPrimarySoft,
  points: palette.amber500,
  pointsSoft: darkPalette.pointsSoft,
  onPointsSoft: darkPalette.onPointsSoft,
  info: '#7FA2F0',
  danger: '#F2A39D',
  overlay: 'rgba(0,0,0,0.6)',
  status: {
    available: {
      bg: darkPalette.primarySoft,
      fg: darkPalette.onPrimarySoft,
      label: lightColors.status.available.label,
    },
    requested: {
      bg: darkPalette.pointsSoft,
      fg: darkPalette.onPointsSoft,
      label: lightColors.status.requested.label,
    },
    accepted: {
      bg: darkPalette.primarySoft,
      fg: darkPalette.onPrimarySoft,
      label: lightColors.status.accepted.label,
    },
    active: {
      bg: darkPalette.infoSoft,
      fg: darkPalette.onInfoSoft,
      label: lightColors.status.active.label,
    },
    completed: {
      bg: darkPalette.surfaceSunken,
      fg: darkPalette.text,
      label: lightColors.status.completed.label,
    },
    declined: {
      bg: darkPalette.dangerSoft,
      fg: darkPalette.onDangerSoft,
      label: lightColors.status.declined.label,
    },
    cancelled: {
      bg: darkPalette.surfaceSunken,
      fg: darkPalette.textMuted,
      label: lightColors.status.cancelled.label,
    },
    returnPending: {
      bg: darkPalette.pointsSoft,
      fg: darkPalette.onPointsSoft,
      label: lightColors.status.returnPending.label,
    },
    disputed: {
      bg: darkPalette.dangerSoft,
      fg: darkPalette.onDangerSoft,
      label: lightColors.status.disputed.label,
    },
    expired: {
      bg: darkPalette.surfaceSunken,
      fg: darkPalette.text,
      label: lightColors.status.expired.label,
    },
    lost: {
      bg: darkPalette.dangerSoft,
      fg: darkPalette.onDangerSoft,
      label: lightColors.status.lost.label,
    },
    overdue: {
      bg: darkPalette.dangerSoft,
      fg: darkPalette.onDangerSoft,
      label: lightColors.status.overdue.label,
    },
  },
} as const;

export type ColorScheme = 'light' | 'dark';
export type ColorSchemePreference = 'system' | ColorScheme;
export type Colors = typeof lightColors | typeof darkColors;

/** Light colors; kept as the default export name for convenience. */
export const colors = lightColors;

export const fonts = {
  display: 'SpaceGrotesk_700Bold',
  heading: 'SpaceGrotesk_600SemiBold',
  body: 'Inter_400Regular',
  bodyMedium: 'Inter_500Medium',
  bodySemibold: 'Inter_600SemiBold',
  bodyBold: 'Inter_700Bold',
} as const;

export const typography = {
  display: {
    fontFamily: fonts.display,
    fontSize: 34,
    lineHeight: 38,
    letterSpacing: -0.5,
  },
  title: { fontFamily: fonts.heading, fontSize: 24, lineHeight: 30 },
  heading: { fontFamily: fonts.bodySemibold, fontSize: 18, lineHeight: 24 },
  body: { fontFamily: fonts.body, fontSize: 16, lineHeight: 24 },
  bodyStrong: { fontFamily: fonts.bodySemibold, fontSize: 16, lineHeight: 24 },
  callout: { fontFamily: fonts.body, fontSize: 14, lineHeight: 20 },
  caption: { fontFamily: fonts.body, fontSize: 13, lineHeight: 18 },
  label: {
    fontFamily: fonts.bodyBold,
    fontSize: 12,
    lineHeight: 16,
    letterSpacing: 0.6,
    textTransform: 'uppercase' as const,
  },
  points: {
    fontFamily: fonts.bodyBold,
    fontSize: 15,
    lineHeight: 20,
    fontVariant: ['tabular-nums'] as const,
  },
} as const;

/** 4 pt scale. */
export const space = {
  0: 0,
  1: 4,
  2: 8,
  3: 12,
  4: 16,
  5: 20,
  6: 24,
  8: 32,
  10: 40,
  12: 48,
  16: 64,
} as const;

export const radius = { sm: 8, md: 12, lg: 16, xl: 24, pill: 999 } as const;

export const shadow = {
  card: {
    shadowColor: '#17211C',
    shadowOpacity: 0.06,
    shadowRadius: 12,
    shadowOffset: { width: 0, height: 4 },
    elevation: 2,
  },
  sheet: {
    shadowColor: '#17211C',
    shadowOpacity: 0.14,
    shadowRadius: 24,
    shadowOffset: { width: 0, height: -6 },
    elevation: 12,
  },
} as const;

/** Read the distance limit from MAX_DISTANCE_KM in app config; this is the design default. */
export const layout = {
  screenPaddingX: space[5],
  minTouch: 44,
  buttonHeight: 52,
  buttonHeightLarge: 56,
  inputHeight: 48,
  tabBarHeight: 84,
  maxContentWidthWeb: 1120,
  maxDistanceKm: 5,
  distanceOptionsKm: ['auto', 0.5, 1, 2, 5, 10] as const,
} as const;

export const motion = {
  fast: 120,
  base: 200,
  slow: 320,
  easing: 'cubic-bezier(0.2, 0, 0, 1)',
} as const;

const base = {
  palette,
  fonts,
  typography,
  space,
  radius,
  shadow,
  layout,
  motion,
} as const;

export function getTheme(scheme: ColorScheme) {
  return {
    ...base,
    scheme,
    colors: scheme === 'dark' ? darkColors : lightColors,
  };
}

/** Resolve the user's setting ("System", "Ljust", "Mörkt") against the OS scheme. */
export function resolveScheme(
  pref: ColorSchemePreference,
  system: ColorScheme | null | undefined,
): ColorScheme {
  return pref === 'system' ? (system ?? 'light') : pref;
}

export const theme = getTheme('light');
export type Theme = ReturnType<typeof getTheme>;
export default theme;
