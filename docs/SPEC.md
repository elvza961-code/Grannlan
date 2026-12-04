# GrannLån product spec

GrannLån lets neighbors see what the people around them are offering to lend, and borrow it using points earned by lending their own things.

Status: agreed with the product owner (Elvis) on 2026-12-04. Change this file through a pull request when a decision changes.

## Decisions

| Question                    | Decision                                                                 |
| --------------------------- | ------------------------------------------------------------------------ |
| Points per loan or per day? | **Per loan.**                                                            |
| Starting points             | **10** for every new account.                                            |
| Deposit against damage      | **None.**                                                                |
| Verification                | Email and phone now. BankID later through an OIDC broker (e.g. Criipto). |
| Max distance                | **5 km.** Only neighbors.                                                |
| Languages                   | Swedish first, English second.                                           |

## Requirements

1. **Platforms.** iOS, Android and web from one codebase (Expo / React Native with web), with a Supabase (Postgres) backend.
2. **Accounts.** Registration is required to use the app. Sign in with email or phone (OTP). Each profile has a name, photo, a verified address (hidden, used only to compute distance), a rating and a point balance. Sign-in is built so BankID can be added later.
3. **Listings.** Photo, title, category, description, condition, point cost per loan, and when the item is available. Owners can pause or remove a listing.
4. **Points catalog.** A fixed table of item types with suggested points (screwdriver 3, drill 6, ladder 8, folding chair 2, trailer 20, and so on; see `packages/shared/src/points.ts`). The owner picks the closest type.
5. **Browse and filter.** Search by item or category, filter by available from/to dates, and set a distance up to 5 km. Results show in a list and on a map, with only the approximate location shown.
6. **Loan flow.** Request, owner accepts or declines, chat to arrange pickup, both confirm handover, both confirm return, then both rate each other. Points are reserved from the borrower when the owner accepts and paid to the lender when the return is confirmed. A cancelled loan releases the reservation.
7. **Point economy.** Points are earned by lending and spent by borrowing. The balance is stored per user and every change is recorded as a ledger transaction (no balance changes without a ledger row). A borrower cannot request an item they cannot afford.
8. **Trust and safety.** Ratings, reporting users or listings, blocking, disputes for damage or no-return, and GDPR (data export and account deletion).
9. **Notifications.** Push and email for requests, replies, chat messages and return reminders.
10. **Design.** Sleek, modern and intuitive.

## Loan states

`requested → accepted → handed_over → returned`, with `declined` and `cancelled` as early exits and `disputed` after handover. The allowed transitions live in `packages/shared/src/loans.ts` and must match the database.
