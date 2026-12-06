# GrannLån database (Supabase)

Postgres schema, business rules and tests for GrannLån. All point and loan
state changes happen in the database, inside one transaction, through RPC
functions. The app never computes or writes balances.

## Layout

| Path                                                 | What                                                                                          |
| ---------------------------------------------------- | --------------------------------------------------------------------------------------------- |
| `migrations/20261204220000_core_schema.sql`          | Tables, enums, ledger, triggers, RLS, photo bucket                                            |
| `migrations/20261204220100_search_and_loan_flow.sql` | `search_listings` and the loan-flow RPCs, `settle_loans` job                                  |
| `migrations/20261204220200_points_catalog.sql`       | Catalog, generated from `design/points-catalog.json`                                          |
| `seed.sql`                                           | Local UAT personas at 0 / 0.8 / 4.9 / 5.0 / 5.2 km north of Anna (password `grannlan-test-1`) |
| `tests/*.test.sql`                                   | pgTAP tests, named after the QA acceptance criteria (AC-…)                                    |
| `scripts/test-local.sh`                              | Runs migrations + seed + tests on a plain local Postgres, no Docker                           |

## Running

With the Supabase CLI (what CI does):

```sh
supabase start
supabase db reset     # migrations + seed
supabase test db      # pgTAP
```

Without Docker (needs `psql`, `pg_prove`, and the `pgtap` extension):

```sh
bash supabase/scripts/test-local.sh
```

Regenerate the catalog after editing `design/points-catalog.json`:

```sh
node supabase/scripts/gen-catalog-sql.mjs design/points-catalog.json > supabase/migrations/<new timestamp>_points_catalog.sql
```

(Add a new migration; don't edit one that has already been applied.)

## Points

Each profile has `points_available` and `points_held`, cached from the
append-only `point_transactions` ledger by `apply_points()`. CHECK constraints
keep both ≥ 0, so no sequence of calls can overdraw.

| Ledger kind    | Effect                                      | When                                                                                                                                                                    |
| -------------- | ------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `signup_grant` | +10 available                               | Once, at first email/phone verification                                                                                                                                 |
| `hold`         | available → held                            | Lender accepts                                                                                                                                                          |
| `release`      | held → available                            | Accepted loan cancelled, no handover by start + 48 h, or dispute refunded                                                                                               |
| `payout`       | borrower held −cost, lender available +cost | Return confirmed by both, or 48 h after the lender confirms without objection                                                                                           |
| `bonus`        | +n available                                | Monthly top-up (balance below 6 gets up to +3, never above 6) and +3 for each of the first 3 listings, paid on that listing's first completed loan; one per `bonus_key` |
| `admin_adjust` | ±n with reason                              | Support only (`admin_adjust_points`)                                                                                                                                    |

Prices are per loan and always the catalog value of the listing's item type.

Earnings (signup grant, payouts, bonuses) are capped so available + held stays at most 100;
the part above the cap is not credited and is recorded in the ledger row's
`forfeited` column. Released holds and support adjustments are not capped.
Conservation: sum(available + held) = minted (signup_grant + bonus +
admin_adjust) − forfeited on payouts.

Economy and distance constants live in one SQL function each
(`max_distance_km`, `auto_radius_steps_km`, `auto_radius_min_items`,
`max_points_balance`, `topup_floor`, `topup_amount`, `first_listing_bonus*`)
and mirror `packages/shared/src/constants.ts` and `economy.ts`.

## Privacy

- `profiles` is readable only by its owner. Other users see `public_profiles`
  (name, avatar, bio, verified badge), never points or contact details.
- `user_locations` is owner-only. Search returns distance rounded to 0.1 km
  and a map point offset 150–400 m, stable per listing.
- `listings` can be read directly only by the owner or a borrower on it;
  browsing goes through `search_listings` / `get_listing`.
- Dates use Swedish local time (`public.today()`), not UTC.

## Loan flow (RPCs callable by signed-in users)

| RPC                                                                            | Who                                                      | Effect                                                                                                                                                              |
| ------------------------------------------------------------------------------ | -------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `set_home_location(lat, lng)`                                                  | anyone                                                   | Stores exact home position (never readable by others)                                                                                                               |
| `search_listings(query, item_type, category, from, to, max_km, limit, offset)` | anyone                                                   | Active listings within the radius (auto by default: smallest of 0.5/1/2/5/10 km with ≥ 20 items; max 10 km), rounded distance, fuzzed map point, chosen `radius_km` |
| `get_listing(listing)`                                                         | anyone                                                   | One listing for the detail screen, same distance/block rules as search                                                                                              |
| `listing_booked_ranges(listing)`                                               | anyone                                                   | Booked date ranges for the date picker                                                                                                                              |
| `request_loan(listing, start, end, message)`                                   | borrower                                                 | `requested`; checks verified, no open dispute, ≤ max distance, dates, availability, balance                                                                         |
| `respond_to_loan(loan, accept)`                                                | lender                                                   | `accepted` (hold, auto-declines overlapping requests) or `declined`                                                                                                 |
| `cancel_loan(loan)`                                                            | borrower (requested), either (accepted)                  | `cancelled`, releases held points                                                                                                                                   |
| `confirm_handover(loan)`                                                       | each party                                               | `on_loan` when both have confirmed                                                                                                                                  |
| `confirm_return(loan)`                                                         | each party                                               | `returned` + payout when both; `return_pending` if lender alone                                                                                                     |
| `dispute_loan(loan, reason)`                                                   | either (on_loan), borrower (return_pending, within 48 h) | `disputed`; points stay held                                                                                                                                        |

Listings carry the owner's `estimated_value_sek` (required, shown to
borrowers, no upper limit); lost items go through `dispute_loan` →
`resolve_dispute(..., 'lost')`.

Service role only: `monthly_topup` (pg_cron, 1st of each month),
`resolve_dispute`, `settle_loans` (pg_cron every 5 min:
expires requests after 48 h, cancels accepted loans with no handover by start

- 48 h, pays out `return_pending` loans after 48 h), `admin_adjust_points`.

Errors are raised as stable codes (`insufficient_points`, `too_far_away`,
`dates_taken`, `invalid_status`, …) for the app to translate. Repeating a call
that already took effect returns the loan unchanged.

## Looking-for posts (GL-58)

`wanted_posts` holds "looking for" posts, shown to neighbors as "Efterfrågas
nära dig". Owners read and edit their own; others browse through RPCs.
Posts expire after 30 days, and a user can have at most 5 open at once.

| RPC                                                     | Effect                                                            |
| ------------------------------------------------------- | ----------------------------------------------------------------- |
| `search_wanted(query, category, max_km, limit, offset)` | Open posts from neighbors within the max distance, blocks applied |
| `wanted_summary(limit)`                                 | Most wanted item types nearby, for the nudge strip                |
| `fulfill_wanted(post, listing)`                         | Owner marks their post fulfilled                                  |

## Minimum age (18+)

`profiles.birth_date` is set once with `set_birth_date(date)`. `is_verified()`
requires a verified email/phone/BankID **and** age 18 or older, so listing,
borrowing and posting are blocked until both are done.
