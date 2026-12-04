# GrannLån product spec

GrannLån lets neighbors see what the people around them are offering to lend, and borrow it using points earned by lending their own things.

Status: agreed with the product owner (Elvis) on 2026-12-04, updated the same day with the research findings (distance, point economy, launch, BankID, trust). Change this file through a pull request when a decision changes.

## Decisions

| Question                    | Decision                                                                                                                                                                                |
| --------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Points per loan or per day? | **Per loan.**                                                                                                                                                                           |
| Starting points             | **10** for every new account.                                                                                                                                                           |
| Deposit against damage      | **None.**                                                                                                                                                                               |
| Verification                | Email and phone for daily sign-in. BankID later, used **once** to verify a new account, through a broker (TIC Identity about 145 SEK/month to start, or Criipto/Idura about €67/month). |
| Distance                    | Radius up to **10 km**. Default is **auto**: the smallest of 0.5, 1, 2, 5, 10 km that shows at least 20 items. In cities that is usually 2 km or less.                                  |
| Point top-up                | Once a month, anyone below **6** points gets up to **3** points, never above 6.                                                                                                         |
| Listing bonus               | **+3** points for each of a user's first **3** listings, paid when that listing completes its first loan.                                                                               |
| Balance cap                 | **100** points (available + held). Payouts and bonuses above the cap are not credited, and the app warns lenders near the cap so they borrow instead.                                   |
| Item value                  | No value ceiling. Every listing states an estimated value in SEK, shown to borrowers; a lost-item process (via disputes) handles items that are not returned.                           |
| Launch                      | One neighborhood at a time, seeded with real listings before opening, with "needed in your area" shown from day one.                                                                    |
| Languages                   | Swedish first, English second.                                                                                                                                                          |

## Requirements

1. **Platforms.** iOS, Android and web from one codebase (Expo / React Native with web), with a Supabase (Postgres) backend.
2. **Accounts.** Registration is required to use the app. Sign in with email or phone (OTP). Each profile has a name, photo, a verified address (hidden, used only to compute distance), a rating and a point balance. Sign-in is built so BankID can be added later.
3. **Listings.** Photo, title, category, description, condition, point cost per loan, and when the item is available. Owners can pause or remove a listing.
4. **Points catalog.** A fixed table of item types with fixed points (owners cannot change the price) (screwdriver 3, drill 6, ladder 8, folding chair 2, trailer 20, and so on; see `design/points-catalog.json`). The owner picks the closest type.
5. **Browse and filter.** Search by item or category, filter by available from/to dates, and set a distance up to 10 km (default auto, see Decisions). Results show in a list and on a map, with only the approximate location shown.
6. **Loan flow.** Request, owner accepts or declines, chat to arrange pickup, both confirm handover, both confirm return, then both rate each other. Points are held from the borrower when the owner accepts and paid to the lender when both confirm the return, or 48 h after the lender confirms it if the borrower has not objected. A cancelled loan releases the reservation.
7. **Point economy.** Points are earned by lending and spent by borrowing, with a monthly top-up, a listing bonus and a balance cap (see Decisions; values in `packages/shared/src/economy.ts`). The balance is stored per user and every change is recorded as a ledger transaction (no balance changes without a ledger row). A borrower cannot request an item they cannot afford.
8. **Trust and safety.** Ratings, reporting users or listings, blocking, disputes for damage or no-return, a required estimated item value shown to borrowers and a lost-item process (there is no deposit), and GDPR (data export and account deletion).
9. **Notifications.** Push and email for requests, replies, chat messages and return reminders.
10. **Design.** Sleek, modern and intuitive.
11. **"Needed in your area".** Neighbors post items they are looking for; open requests nearby show on the home screen so lenders know what to list.
12. **Launch.** Open one neighborhood at a time, seeded with real listings before invitations go out.

## Loan states

`requested → accepted → on_loan → return_pending → returned → closed`, with `declined`, `cancelled` and `expired` (48 h unanswered) as early exits, and `disputed → returned | lost` after handover. The lender is paid when both confirm the return, or 48 h after the lender confirms if the borrower has not objected. Full table: `docs/qa/loan-state-machine.md`. The allowed transitions live in `packages/shared/src/loans.ts` and must match the database.
