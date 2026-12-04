# GrannLån database (Supabase)

Postgres schema, business rules and tests for GrannLån. All point and loan
state changes happen in the database, inside one transaction, through RPC
functions. The app never computes or writes balances.

## Layout

| Path | What |
|---|---|
| `migrations/20261204220000_core_schema.sql` | Tables, enums, ledger, triggers, RLS, photo bucket |
| `migrations/20261204220100_search_and_loan_flow.sql` | `search_listings` and the loan-flow RPCs, `settle_loans` job |
| `migrations/20261204220200_points_catalog.sql` | Catalog, generated from `design/points-catalog.json` |
| `seed.sql` | Local UAT personas at 0 / 0.8 / 4.9 / 5.0 / 5.2 km (password `grannlan-test-1`) |
| `tests/*.test.sql` | pgTAP tests, named after the QA acceptance criteria (AC-…) |
| `scripts/test-local.sh` | Runs migrations + seed + tests on a plain local Postgres, no Docker |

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

| Ledger kind | Effect | When |
|---|---|---|
| `signup_grant` | +10 available | Once, at first email/phone verification |
| `hold` | available → held | Lender accepts |
| `release` | held → available | Accepted loan cancelled, no handover by start + 48 h, or dispute refunded |
| `payout` | borrower held −cost, lender available +cost | Return confirmed by both, or 48 h after the lender confirms without objection |
| `bonus` | +n available | Reserved for upcoming bonus features |
| `admin_adjust` | ±n with reason | Support only (`admin_adjust_points`) |

Prices are per loan and always the catalog value of the listing's item type.

## Privacy

- `profiles` is readable only by its owner. Other users see `public_profiles`
  (name, avatar, bio, verified badge), never points or contact details.
- `user_locations` is owner-only. Search returns distance rounded to 0.1 km
  and a map point offset 150–400 m, stable per listing.
- `listings` can be read directly only by the owner or a borrower on it;
  browsing goes through `search_listings` / `get_listing`.
- Dates use Swedish local time (`public.today()`), not UTC.

## Loan flow (RPCs callable by signed-in users)

| RPC | Who | Effect |
|---|---|---|
| `set_home_location(lat, lng)` | anyone | Stores exact home position (never readable by others) |
| `search_listings(query, item_type, category, from, to, max_km, limit, offset)` | anyone | Active listings within ≤ 5 km, rounded distance, fuzzed map point |
| `get_listing(listing)` | anyone | One listing for the detail screen, same distance/block rules as search |
| `listing_booked_ranges(listing)` | anyone | Booked date ranges for the date picker |
| `request_loan(listing, start, end, message)` | borrower | `requested`; checks verified, ≤ 5 km, dates, availability, balance |
| `respond_to_loan(loan, accept)` | lender | `accepted` (hold, auto-declines overlapping requests) or `declined` |
| `cancel_loan(loan)` | borrower (requested), either (accepted) | `cancelled`, releases held points |
| `confirm_handover(loan)` | each party | `on_loan` when both have confirmed |
| `confirm_return(loan)` | each party | `returned` + payout when both; `return_pending` if lender alone |
| `dispute_loan(loan, reason)` | either (on_loan), borrower (return_pending, within 48 h) | `disputed`; points stay held |

Service role only: `resolve_dispute`, `settle_loans` (pg_cron every 5 min:
expires requests after 48 h, cancels accepted loans with no handover by start
+ 48 h, pays out `return_pending` loans after 48 h), `admin_adjust_points`.

Errors are raised as stable codes (`insufficient_points`, `too_far_away`,
`dates_taken`, `invalid_status`, …) for the app to translate. Repeating a call
that already took effect returns the loan unchanged.
