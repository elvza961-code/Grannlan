# GrannLån QA and UAT

This folder holds the quality plan for GrannLån, the neighbour item-lending app (iOS, Android, web) with a points economy.

| File                                             | What it is                                                                                                                                      |
| ------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------- |
| [acceptance-criteria.md](acceptance-criteria.md) | Testable acceptance criteria per feature, with IDs (`AC-<AREA>-<n>`). Every PR that implements a feature should reference the IDs it satisfies. |
| [loan-state-machine.md](loan-state-machine.md)   | The loan lifecycle: allowed transitions, who may trigger them, and the ledger effect of each. The single source of truth for points movement.   |
| [uat-plan.md](uat-plan.md)                       | User acceptance testing: personas, test data, scripted scenarios, entry/exit criteria and sign-off.                                             |
| [test-strategy.md](test-strategy.md)             | Which layer tests what (unit, integration, API, E2E web, E2E mobile), CI gates, and the bug report format.                                      |

## Locked product decisions (from the spec, 2026-12-04)

- Points are charged **per loan**, not per day.
- Every new account starts with **10 points**.
- **No deposit** is taken.
- Owners **cannot change** an item's point cost; it is always the catalog value for the item type.
- Neighbours should be verified with **BankID** if a free or affordable integration exists; otherwise email verification plus address check is the fallback. The criteria below cover both and mark BankID-only ones.
- Proximity is capped at **10 km** (`MAX_DISTANCE_KM`), default radius **Auto** (smallest of 0.5/1/2/5/10 km with at least 20 items).
- Economy: monthly top-up toward **6** (max +3), **+3** for each of the first **3** listings when it completes its first loan, balance cap **100** (available + held; excess not credited), every listing has an estimated value in SEK (no upper limit), and lost items go through disputes.
- The lender is paid when both confirm the return, or **automatically 48 hours after the lender confirms** if the borrower hasn't objected. An objection opens a dispute.
- Scope added: "looking for" posts, reservation calendar with waitlist, point bonuses, banned items and admin moderation, terms of use, FAQ, neighbourhood groups, and a settings panel with Swedish/English and dark mode. Later also: QR handover, before/after photos, invite bonuses, bundles, impact stats, badges, favourites and accessibility from the start.

## Open questions QA needs answered

These change expected results. Until they are answered, tests assume the **default** shown.

| #   | Question                                                                                         | Default assumed                                                                    |
| --- | ------------------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------- |
| Q2  | When is the borrower's balance checked: at request, at accept, or both?                          | Both. Request is blocked if available balance < cost; accept re-checks atomically. |
| Q3  | Can a borrower have several pending requests whose total exceeds their balance?                  | Yes, pending requests do not hold points. Only accept holds.                       |
| Q4  | How long before an unanswered request expires?                                                   | 48 hours.                                                                          |
| Q5  | Who resolves a dispute, and what happens to held points?                                         | Held points stay frozen until an admin resolves it.                                |
| Q6  | Is the distance limit measured from the user's verified home address or their live GPS position? | Verified home address.                                                             |
| Q8  | Do group-only listings still require the distance limit?                                         | Yes.                                                                               |
| Q9  | Is the 5-star-return bonus still planned alongside the listing bonus?                            | Post-launch, +1 to the lender, subject to the cap.                                 |
| Q10 | Does a QR-confirmed return pay out immediately?                                                  | Yes, it counts as both parties confirming.                                         |
| Q11 | Invite bonus amount and monthly cap?                                                             | 3 points, max 10 invites paid per month.                                           |
| Q7  | Can a user with active loans delete their account?                                               | No, deletion is blocked until all loans are closed.                                |
