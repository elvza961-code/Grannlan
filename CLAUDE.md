# GrannLån: conventions for contributors and agents

Product spec: `docs/SPEC.md`. Read it before building features; update it in the same PR when a product decision changes.

## Stack

- pnpm 10 workspaces, Node 22, TypeScript strict (`noUncheckedIndexedAccess` on).
- `apps/mobile`: Expo SDK 58, expo-router (file routes in `apps/mobile/src/app/`), React Native + react-native-web. Import app code via `@/…` (maps to `apps/mobile/src`). See `apps/mobile/AGENTS.md` for Expo-specific rules.
- `packages/shared` (`@grannlan/shared`): pure TypeScript, no React or Supabase imports. Business constants (STARTING_POINTS, MAX_DISTANCE_KM), the points catalog, distance helpers and loan state transitions live here so app and tests share one source of truth.
- `supabase/`: Postgres schema, RLS policies, RPC functions, seed, pgTAP tests. Owned by the fullstack role.

## Rules

- Add Expo/React Native packages with `npx expo install <pkg>` from `apps/mobile` (set `EXPO_OFFLINE=1` if api.expo.dev is unreachable), not `pnpm add`, so versions match the SDK.
- Never edit `ios/` or `android/`; they are generated. Configure native behavior in `app.json`.
- Points move only through database functions that write a ledger row in the same transaction. The client never updates a balance directly.
- Location: store exact coordinates server-side only; the client receives approximate distance (`formatApproxDistance`).
- Only `EXPO_PUBLIC_*` env vars reach the app, and they are public. Secrets (service role key, broker secrets) stay server-side. Never commit `.env`.
- User-facing strings go through `apps/mobile/src/i18n` with Swedish first, English second.

## Tests

- Shared logic: Vitest, in `packages/shared/test/`.
- Components/screens: Jest (`jest-expo`) + `@testing-library/react-native`, in `__tests__/` next to the code. `render` is async in RNTL 14: `await render(...)`.
- Database: pgTAP in `supabase/tests/`, run with `supabase test db` against a real Postgres. Ledger and concurrency rules must be tested there, not with mocks.
- Web smoke: Playwright in `e2e/`, run against `pnpm build:web` output. Locally, set `PW_CHROMIUM_PATH` to use a preinstalled Chromium.

Before opening a PR run `pnpm check` (and `pnpm build:web && pnpm e2e` for UI changes). CI must be green before merge.

## Git

- Branch per piece of work, PR into `main`, squash merge.
- Keep PRs focused; do not reformat files you did not change.
