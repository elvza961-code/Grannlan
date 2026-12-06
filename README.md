# GrannLån

Borrow and lend things with your neighbors, paid in points. iOS, Android and web from one Expo codebase, backed by Supabase (Postgres).

See [docs/SPEC.md](docs/SPEC.md) for the product spec.

## Repo layout

```
apps/mobile/        Expo app (React Native + web), expo-router, routes in src/app/
packages/shared/    @grannlan/shared: domain constants, points catalog, geo + loan rules (Vitest)
supabase/           Database migrations, seed, RPC functions and pgTAP tests (Supabase CLI)
e2e/                Playwright web smoke tests against the static web export
docs/               Spec, QA plans, design notes
```

## Getting started

Requirements: Node 22 (`.nvmrc`), pnpm 10 (`corepack enable`), Docker for the local database.

```sh
pnpm install
cp apps/mobile/.env.example apps/mobile/.env   # fill in Supabase URL + anon key
supabase start                                  # local Postgres + Auth (once supabase/ exists)
pnpm dev                                        # Expo dev server (press w for web, i/a for simulators)
```

## Commands

| Command                 | What it does                                        |
| ----------------------- | --------------------------------------------------- |
| `pnpm dev` / `pnpm web` | Start the Expo dev server / web                     |
| `pnpm lint`             | ESLint over the whole repo                          |
| `pnpm format`           | Prettier write (`format:check` in CI)               |
| `pnpm typecheck`        | `tsc --noEmit` in every workspace                   |
| `pnpm test`             | Vitest (shared) and Jest + Testing Library (mobile) |
| `pnpm test:coverage`    | Same, with coverage                                 |
| `pnpm build:web`        | Static web export to `apps/mobile/dist`             |
| `pnpm e2e`              | Playwright smoke tests (run `build:web` first)      |
| `pnpm check`            | format, lint, typecheck and tests, as CI does       |

## CI

GitHub Actions (`.github/workflows/ci.yml`) runs on every pull request:

- **checks**: format, lint, typecheck, unit tests with coverage
- **web-smoke**: builds the web export and runs Playwright (desktop Chrome + Pixel 7)
- **database**: when `supabase/config.toml` exists, starts Postgres with the Supabase CLI, applies migrations and seed, lints SQL and runs pgTAP tests in `supabase/tests/`
