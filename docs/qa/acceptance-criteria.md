# Acceptance criteria

**Release scope:** sections 1–9, 12 (moderation), 13 (terms/FAQ), 15 (settings) and 21 (accessibility) are **MVP**. Sections 10, 11, 14, 16–20, the 5-star and invite bonus rules and BankID-only criteria are **post-launch** per the backlog (docs/backlog/BACKLOG.md). MVP sign-in is email or phone one-time code; BankID comes later.

Format: each criterion has an ID, is written so a test can pass or fail it, and is tagged with the lowest test layer that should cover it: **U** unit, **I** integration (API + real DB), **E** end-to-end (web or mobile UI), **M** manual/UAT only.

"Must" = release blocker. "Should" = fix before public launch.

---

## 1. Accounts and authentication (AUTH)

| ID         | Criterion                                                                                                                                                                                                                                                                                                   | Layer          |
| ---------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------- |
| AC-AUTH-1  | Must: a visitor who is not signed in can see only the landing, sign-up and sign-in screens. Every listing, profile, loan and points endpoint returns 401 without a valid session.                                                                                                                           | I, E           |
| AC-AUTH-2  | Must: sign-up with email or phone (one-time code) requires a valid email or Swedish mobile number, name, and home address. Missing or invalid fields show an inline error and create no account.                                                                                                            | I, E           |
| AC-AUTH-3  | Must: an email already registered (case-insensitive, trimmed) cannot register again. The error does not reveal whether the email exists to an unauthenticated caller beyond the sign-up form's standard message.                                                                                            | I              |
| AC-AUTH-4  | Must: an account cannot list, request or lend until its email is verified (and BankID completed, if BankID is enabled).                                                                                                                                                                                     | I, E           |
| AC-AUTH-5  | Must: the 10-point `SIGNUP_GRANT` is created exactly once, at verification, never at unverified sign-up. Re-verifying, re-logging in or re-sending the email does not grant again.                                                                                                                          | I              |
| AC-AUTH-6  | Must (BankID): one personal identity number can be linked to only one account. A second account attempting the same BankID is refused. This blocks farming the 10-point grant.                                                                                                                              | I              |
| AC-AUTH-7  | Must: one-time codes are 6+ digits, single-use, expire within 10 minutes, are stored only hashed (or by the auth provider), and are never logged. If passwords are added later they are hashed with bcrypt/argon2/scrypt.                                                                                   | I, code review |
| AC-AUTH-8  | Must: a wrong or expired code gives one generic error. After 5 wrong codes the code is invalidated; code sends are rate-limited (default max 5 per hour per email/phone and per IP).                                                                                                                        | I              |
| AC-AUTH-9  | Must: a user can sign out of all devices from settings, which invalidates every other session.                                                                                                                                                                                                              | I              |
| AC-AUTH-10 | Must: sign-out invalidates the session/refresh token server side; reusing it returns 401.                                                                                                                                                                                                                   | I              |
| AC-AUTH-11 | Must: a user can only read and change their own profile, listings, loans and ledger. Changing an id in the URL or payload to another user's returns 403/404.                                                                                                                                                | I              |
| AC-AUTH-12 | Must: the user's exact home address and coordinates are never returned by any API to another user.                                                                                                                                                                                                          | I              |
| AC-AUTH-14 | Must: users must be 18 or older to list, request or post. The birth date is entered once (`set_birth_date`), the user can't change it afterwards (`birth_date_already_set`), and a user under 18 or with no birth date gets `verification_required`. When BankID arrives, the birth date comes from BankID. | I, E           |
| AC-AUTH-13 | Should: sessions persist across app restarts on iOS/Android and survive a browser refresh on web.                                                                                                                                                                                                           | E              |

## 2. Listings and points catalog (LIST)

| ID        | Criterion                                                                                                                                                                                           | Layer |
| --------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----- |
| AC-LIST-1 | Must: the catalog contains item types with fixed integer points ≥ 1 (e.g. screwdriver 3, drill 6, ladder 8, folding chair 2, trailer 20).                                                           | U     |
| AC-LIST-2 | Must: creating a listing requires a title, a catalog item type, at least one photo, condition and an availability range. The point cost is set from the chosen item type (owners cannot change it). | I, E  |
| AC-LIST-3 | Must: the API rejects a listing whose cost is missing, zero, negative, non-integer, or differs from the catalog value, even if the client sends it.                                                 | I     |
| AC-LIST-4 | Must: availability "from" must be today or later and "to" must be on or after "from".                                                                                                               | U, I  |
| AC-LIST-5 | Must: an owner can edit, pause and remove their listing. Paused and removed listings disappear from search within one refresh.                                                                      | I, E  |
| AC-LIST-6 | Must: a listing with an accepted or on-loan loan cannot be removed; it can only be paused. Editing it does not change the cost of loans already requested.                                          | I     |
| AC-LIST-7 | Should: photos are resized/compressed on upload, and EXIF location data is stripped.                                                                                                                | I     |
| AC-LIST-9 | Must: every listing has an estimated value in SEK (whole number > 0). There is no upper limit (decided by Elvis); the value is shown to borrowers and used in lost-item disputes.                   | I, E  |
| AC-LIST-8 | Must: a user cannot edit, pause or remove another user's listing.                                                                                                                                   | I     |

## 3. Search, filter and proximity (SRCH)

Distance is the great-circle (haversine) distance between the searcher's verified home location and the listing owner's verified home location, computed **on the server**.

| ID         | Criterion                                                                                                                                                                                                                                                                        | Layer       |
| ---------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------- |
| AC-SRCH-1  | Must: results never include a listing farther than `MAX_DISTANCE_KM` (10 km) from the searcher, whatever radius the client sends (e.g. `radius=50` is clamped). Tests import `MAX_DISTANCE_KM` instead of hard-coding 10.                                                        | I           |
| AC-SRCH-2  | Must: boundary at the cap. A listing at 9.99 km is included, at exactly 10.00 km is included, at 10.01 km is excluded. The same inclusive rule holds for each chosen radius (e.g. 4.99/5.00/5.01 with radius 5).                                                                 | U, I        |
| AC-SRCH-3  | Must: the radius control offers 0.5, 1, 2, 5 and 10 km plus "Auto", and results match the chosen radius.                                                                                                                                                                         | E           |
| AC-SRCH-13 | Must: Auto (the default) picks the smallest of 0.5, 1, 2, 5, 10 km with at least 20 matching items, or 10 km if none has 20. The chosen value is shown and the user can override it. Counts use the same visibility rules as search (own, blocked and paused listings excluded). | U, I, E     |
| AC-SRCH-4  | Must: the distance shown on each result is rounded (e.g. to 100 m) and is within 250 m of the true distance (shown as ~100 m steps under 1 km, ~0.5 km steps above).                                                                                                             | U           |
| AC-SRCH-5  | Must: the map shows an approximate location only. The shown point is offset from the real address by 150–400 m, and the offset is stable per listing (the same on every request) so it cannot be averaged out. No API response contains exact coordinates of another user.       | I           |
| AC-SRCH-6  | Must: free-text search on item matches title and category, case-insensitive, including Swedish characters å, ä, ö ("såg" finds "Såg" and "Bågsåg").                                                                                                                              | I           |
| AC-SRCH-7  | Must: category filter returns only listings in that category.                                                                                                                                                                                                                    | I           |
| AC-SRCH-8  | Must: date filter "borrow from X to Y" returns only listings whose availability range fully contains [X, Y] and that have no accepted or on-loan loan overlapping [X, Y].                                                                                                        | I           |
| AC-SRCH-9  | Must: the searcher's own listings, paused/removed listings, and listings by users they have blocked or who blocked them are excluded.                                                                                                                                            | I           |
| AC-SRCH-10 | Must: filters combine with AND. Clearing a filter restores the wider result set.                                                                                                                                                                                                 | I, E        |
| AC-SRCH-11 | Should: an empty result shows a helpful empty state (e.g. "Inga saker inom 2 km. Prova 5 km.").                                                                                                                                                                                  | E           |
| AC-SRCH-12 | Should: search responds in under 1 s at p95 with 10,000 listings in the 10 km area.                                                                                                                                                                                              | performance |

## 4. Date availability and booking (DATE)

Dates are calendar days in **Europe/Stockholm**, inclusive at both ends.

| ID        | Criterion                                                                                                                                                                                                            | Layer |
| --------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----- |
| AC-DATE-1 | Must: a request's [from, to] must lie inside the listing's availability range.                                                                                                                                       | U, I  |
| AC-DATE-2 | Must: a request cannot start in the past, and "to" must be ≥ "from".                                                                                                                                                 | U, I  |
| AC-DATE-3 | Must: two loans on the same listing that are ACCEPTED or ON_LOAN can never overlap. A loan 1–3 Jan and another 3–5 Jan overlap (inclusive) and the second is refused at accept. 1–3 and 4–5 do not overlap.          | U, I  |
| AC-DATE-4 | Must: if two overlapping requests are accepted at the same moment (concurrent requests), exactly one succeeds and the other returns a conflict. Enforced in the database (constraint or lock), not only in app code. | I     |
| AC-DATE-5 | Must: when a request is accepted, other pending requests that overlap it are automatically declined, and those borrowers are notified.                                                                               | I     |
| AC-DATE-6 | Must: the date picker disables dates outside availability and dates already booked.                                                                                                                                  | E     |
| AC-DATE-7 | Must: dates are correct across the DST changes (last Sunday of March and October) and for a user whose device is set to another time zone.                                                                           | U     |

## 5. Point ledger (PTS)

See [loan-state-machine.md](loan-state-machine.md) for the transaction types.

| ID        | Criterion                                                                                                                                                                                                                                                                                                                                                      | Layer |
| --------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----- |
| AC-PTS-1  | Must: a new verified user has available = 10, held = 0, and exactly one ledger row (`SIGNUP_GRANT`, +10).                                                                                                                                                                                                                                                      | I     |
| AC-PTS-2  | Must: **no negative balance.** No sequence of API calls can make available or held < 0. Enforced with a database CHECK constraint or equivalent, in addition to app logic.                                                                                                                                                                                     | U, I  |
| AC-PTS-3  | Must: a request is refused if the borrower's available balance < listing cost, with a clear message ("Du har 4 poäng, lånet kostar 6").                                                                                                                                                                                                                        | I, E  |
| AC-PTS-4  | Must: **correct hold.** On accept, borrower available decreases by cost and held increases by cost, in the same transaction as the state change. Lender balance is unchanged.                                                                                                                                                                                  | I     |
| AC-PTS-5  | Must: **correct release.** Cancelling an ACCEPTED loan (by either party or by timeout) returns exactly cost from held to available for the borrower.                                                                                                                                                                                                           | I     |
| AC-PTS-6  | Must: **correct payout.** When the second party confirms return, borrower held decreases by cost and lender available increases by cost. Total points in the system are unchanged by the loan.                                                                                                                                                                 | I     |
| AC-PTS-7  | Must: **no double spend.** A borrower with 6 points and two pending 6-point requests: if both lenders accept concurrently, exactly one accept succeeds; the other fails with "insufficient points" and the request stays REQUESTED (or is declined), and the borrower ends with available 0, held 6.                                                           | I     |
| AC-PTS-8  | Must: **idempotency.** Submitting accept, cancel, confirm handover or confirm return twice (double tap, network retry) applies its ledger effect once.                                                                                                                                                                                                         | I     |
| AC-PTS-9  | Must: declining, cancelling or expiring a REQUESTED loan creates no ledger rows.                                                                                                                                                                                                                                                                               | I     |
| AC-PTS-10 | Must: a user cannot request their own listing.                                                                                                                                                                                                                                                                                                                 | I     |
| AC-PTS-11 | Must: the balance shown in the app equals the sum of the user's ledger rows. A reconciliation job/query finds zero mismatches across all users.                                                                                                                                                                                                                | I     |
| AC-PTS-12 | Must: conservation. Sum of all users' (available + held) = sum of `SIGNUP_GRANT` + `BONUS` (incl. top-ups and listing bonuses) + `ADMIN_ADJUST` − points not credited because of the balance cap. Every uncredited amount is recorded on the ledger, so the equation is computable from ledger rows alone. Checked by a test after every integration test run. | I     |
| AC-PTS-13 | Must: ledger rows cannot be updated or deleted by the API. Corrections are new `ADMIN_ADJUST` rows with a reason and actor.                                                                                                                                                                                                                                    | I     |
| AC-PTS-14 | Must: no client-supplied field can set a balance or a transaction amount.                                                                                                                                                                                                                                                                                      | I     |
| AC-PTS-16 | Must: listing bonus. +3 points to the lender the first time a listing completes a loan with outcome RETURNED (not LOST, not cancelled), for at most 3 listings per user and once per listing (key `first_listing:<listing_id>`). Creating listings alone pays nothing. Subject to the 100 cap.                                                                 | U, I  |
| AC-PTS-18 | Must: monthly top-up. Once per calendar month, a user whose available + held is below 6 gets min(3, 6 − balance). Balance 0 → +3, 4 → +2, 5 → +1, 6 or more → 0. One ledger row per user per month; re-running the job the same month pays nothing.                                                                                                            | U, I  |
| AC-PTS-19 | Must: balance cap. available + held never exceeds 100. A payout or bonus that would exceed it credits only up to 100 (`creditableAmount`); the borrower is still charged the full cost.                                                                                                                                                                        | U, I  |
| AC-PTS-20 | Must: a lender exactly at 100 who receives a payout gets 0 credited, and the return still completes (state RETURNED, borrower charged, a ledger row recording the uncredited amount). It must not fail on a zero-delta constraint.                                                                                                                             | I     |
| AC-PTS-21 | Should: lenders at or above a warning threshold (e.g. 80) see a nudge to borrow instead, and the accept screen shows how many points will actually be credited when they're near the cap.                                                                                                                                                                      | E     |
| AC-PTS-17 | Should: an admin dashboard shows total points in circulation, points created via bonuses per week, and the share of users with 0 points, so the economy can be tuned.                                                                                                                                                                                          | I     |
| AC-PTS-15 | Should: the user can see their transaction history with date, item, counterparty and amount.                                                                                                                                                                                                                                                                   | E     |

## 6. Loan flow (LOAN)

| ID         | Criterion                                                                                                                                                                       | Layer |
| ---------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----- |
| AC-LOAN-1  | Must: every transition in the [state machine](loan-state-machine.md) works and produces the listed ledger effect.                                                               | I     |
| AC-LOAN-2  | Must: every transition not in the table is refused (409) and changes nothing, e.g. confirm return on REQUESTED, accept on CANCELLED, borrower accepting their own request.      | I     |
| AC-LOAN-3  | Must: only the lender can accept/decline; only the borrower can cancel a REQUESTED loan; only the two participants can confirm handover/return or open a dispute.               | I     |
| AC-LOAN-4  | Must: handover needs confirmation from both parties. One confirmation alone does not change state.                                                                              | I, E  |
| AC-LOAN-4a | Must: payout happens when both confirm the return, or 48 h after the lender confirms if the borrower has not objected. A borrower confirmation alone never pays out.            | I     |
| AC-LOAN-4b | Must: at 47 h 59 m after lender confirmation no payout has happened; at 48 h the job pays exactly once, even if the job runs twice or the borrower confirms at the same moment. | I     |
| AC-LOAN-4c | Must: a borrower objection within the 48 h moves the loan to DISPUTED and blocks the automatic payout; an objection after payout is refused.                                    | I     |
| AC-LOAN-4d | Must: the borrower is notified when the lender confirms return, with the deadline to object shown in local time.                                                                | I, E  |
| AC-LOAN-5  | Must: unanswered requests expire after 48 h (Q4) and accepted loans with no handover by start date + 48 h are cancelled with `RELEASE`.                                         | I     |
| AC-LOAN-6  | Must: a chat thread opens when a request is created, visible only to the two participants.                                                                                      | I, E  |
| AC-LOAN-7  | Must: after RETURNED, each party can rate the other once (1–5 stars, optional comment). Ratings are visible on profiles after both rate or after 14 days.                       | I, E  |
| AC-LOAN-9  | Must: lost-item process. Resolving a dispute as LOST pays the lender, pauses the listing, flags the borrower for admin review, and is explained in the terms and FAQ.           | I, M  |
| AC-LOAN-10 | Must: a borrower with an open dispute cannot create new loan requests (error `open_dispute`) until it is resolved (terms §7).                                                   | I     |
| AC-LOAN-8  | Must: an open dispute keeps points held until an admin resolves it.                                                                                                             | I     |

## 7. Trust, safety and privacy (SAFE)

| ID        | Criterion                                                                                                                                                                           | Layer |
| --------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----- |
| AC-SAFE-1 | Must: users can report a listing or user with a reason; reports reach an admin queue.                                                                                               | I     |
| AC-SAFE-2 | Must: blocking hides each user's listings from the other, prevents new requests and chat between them, and does not cancel loans already in progress.                               | I     |
| AC-SAFE-3 | Must (GDPR): a user can export their data (profile, listings, loans, ledger, messages) as a machine-readable file.                                                                  | I     |
| AC-SAFE-4 | Must (GDPR): a user with no active loans can delete their account. Personal data is removed or anonymised; ledger rows are kept with the user anonymised so totals still reconcile. | I     |
| AC-SAFE-5 | Must: user-supplied text (titles, descriptions, chat) is escaped on display; no script injection on web.                                                                            | I, E  |

## 8. Notifications (NOTIF)

| ID         | Criterion                                                                                                                 | Layer |
| ---------- | ------------------------------------------------------------------------------------------------------------------------- | ----- |
| AC-NOTIF-1 | Must: the lender gets a push (and email if push is off) on a new request; the borrower gets one on accept/decline/expire. | I, M  |
| AC-NOTIF-2 | Must: both parties get a reminder the day before the loan's end date.                                                     | I     |
| AC-NOTIF-3 | Should: tapping a notification opens the right loan or chat.                                                              | E, M  |
| AC-NOTIF-4 | Should: users can turn off each notification type except security emails.                                                 | E     |

## 9. Design, accessibility and language (UX)

| ID      | Criterion                                                                                                                                    | Layer |
| ------- | -------------------------------------------------------------------------------------------------------------------------------------------- | ----- |
| AC-UX-1 | Must: Swedish is the default; English is selectable; no untranslated keys appear in either language.                                         | U, E  |
| AC-UX-2 | Must: a first-time user can find an item and send a request in under 2 minutes without help (UAT task).                                      | M     |
| AC-UX-3 | Must: text contrast meets WCAG 2.1 AA; all interactive elements have accessible labels; tap targets ≥ 44×44 pt.                              | E, M  |
| AC-UX-4 | Must: the app works on iOS 16+, Android 10+, and the latest two versions of Chrome, Safari, Firefox and Edge, at 360 px width up to desktop. | M     |
| AC-UX-5 | Should: every network action shows loading, success and error states; offline shows a clear message instead of a blank screen.               | E     |

## 10. "Looking for" posts (WANT)

| ID        | Criterion                                                                                                                                                                                       | Layer |
| --------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----- |
| AC-WANT-1 | Must: a verified user can post a request for an item (title, category, optional dates, optional max points).                                                                                    | I, E  |
| AC-WANT-2 | Must: posts are visible only to users within the distance limit (`MAX_DISTANCE_KM`) (same rules as AC-SRCH-1, 2, 5, 9).                                                                         | I     |
| AC-WANT-3 | Must: a neighbour can answer by linking an existing or new listing; the poster is notified and can request it through the normal loan flow.                                                     | I, E  |
| AC-WANT-4 | Must: posts expire after 30 days and can be closed by the author; closed posts disappear from feeds. A user has at most 5 open posts, enforced on create and on reopen (`too_many_open_posts`). | I     |
| AC-WANT-5 | Must: banned-item rules (AC-MOD-1) apply to posts too.                                                                                                                                          | I     |

## 11. Reservations calendar and waitlist (RES)

| ID       | Criterion                                                                                                                       | Layer |
| -------- | ------------------------------------------------------------------------------------------------------------------------------- | ----- |
| AC-RES-1 | Must: each listing shows a calendar with available, booked (accepted/on loan) and unavailable days.                             | E     |
| AC-RES-2 | Must: future bookings follow AC-DATE-1 to 7; the calendar never offers a booked day.                                            | I, E  |
| AC-RES-3 | Must: a user can join the waitlist for a booked period. If that loan is cancelled, waitlisted users are notified in join order. | I     |
| AC-RES-4 | Must: joining the waitlist holds no points; points are held only on accept.                                                     | I     |
| AC-RES-5 | Should: a user can leave the waitlist and does not get further notifications.                                                   | I     |
| AC-RES-6 | Should: a maximum booking horizon (default 90 days ahead) is enforced.                                                          | I     |

## 12. Rules and moderation (MOD)

| ID       | Criterion                                                                                                                                                                      | Layer |
| -------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ----- |
| AC-MOD-1 | Must: a configurable banned list (e.g. weapons, medicines, alcohol, tobacco) blocks matching categories and flags matching keywords in titles/descriptions on create and edit. | I     |
| AC-MOD-2 | Must: an admin view lists reports with the reported item/user, reason, reporter and date, and lets admins hide a listing, warn, suspend or ban a user, and resolve disputes.   | I, E  |
| AC-MOD-3 | Must: admin endpoints return 403 for non-admins. Every admin action is logged with actor, time and reason.                                                                     | I     |
| AC-MOD-4 | Must: a suspended user cannot sign in to list, request or chat; their listings are hidden; their active loans can still be completed.                                          | I     |

## 13. Terms of use and FAQ (TERMS)

| ID         | Criterion                                                                                                                                                   | Layer |
| ---------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------- | ----- |
| AC-TERMS-1 | Must: sign-up requires accepting the terms and privacy policy; the accepted version and time are stored.                                                    | I, E  |
| AC-TERMS-2 | Must: when the terms change, users must accept the new version on next launch before continuing.                                                            | I, E  |
| AC-TERMS-3 | Must: the terms state who is responsible for damage or loss and how disputes are handled, and are reachable from settings and from the loan screen.         | M     |
| AC-TERMS-4 | Must: an FAQ page in Swedish and English covers points, the 48 h payout rule, disputes, privacy and BankID, reachable from settings and without signing in. | E, M  |

## 14. Neighbourhood groups (GRP)

| ID       | Criterion                                                                                                                                                                                 | Layer |
| -------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----- |
| AC-GRP-1 | Must: a user can create a group (e.g. a BRF) and invite members via link or code.                                                                                                         | I, E  |
| AC-GRP-2 | Must: a listing can be shown to everyone within the distance limit (`MAX_DISTANCE_KM`) or only to selected groups.                                                                        | I     |
| AC-GRP-3 | Must: group-only listings never appear to non-members, including through search, direct link or API.                                                                                      | I     |
| AC-GRP-4 | Must: group membership does not bypass the distance limit for public listings (decide with Elvis whether group listings ignore distance; default: they still require the distance limit). | I     |
| AC-GRP-5 | Must: group admins can remove members; removed members lose access to group-only listings immediately, without affecting loans in progress.                                               | I     |

## 15. Settings: language and dark mode (SET)

| ID       | Criterion                                                                                                                                                                                | Layer |
| -------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----- |
| AC-SET-1 | Must: settings let the user pick Swedish or English. The change applies immediately on every screen without restarting, and persists across restarts and devices (saved to the account). | E     |
| AC-SET-2 | Must: on first launch the language follows the device language if Swedish or English, otherwise Swedish.                                                                                 | E     |
| AC-SET-3 | Must: emails and push notifications use the user's chosen language.                                                                                                                      | I     |
| AC-SET-4 | Must: dark mode offers Light, Dark and System. System follows the OS setting and updates live when the OS changes.                                                                       | E     |
| AC-SET-5 | Must: every screen, including maps, date pickers, modals and empty states, is readable in dark mode and meets WCAG AA contrast.                                                          | E, M  |
| AC-SET-6 | Should: dates and numbers are formatted for the chosen language (e.g. "4 dec" vs "Dec 4").                                                                                               | U     |

## 16. QR handover and before/after photos (QR)

| ID         | Criterion                                                                                                                                                                   | Layer |
| ---------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----- |
| AC-QR-1    | Must: at handover and return, the lender's app shows a QR code for that loan; the borrower scanning it confirms that step for both parties in one tap.                      | I, E  |
| AC-QR-2    | Must: a QR code is single-use, tied to one loan and one step, and expires after 10 minutes. Scanning an expired, reused or other-loan code is refused with no state change. | I     |
| AC-QR-3    | Must: only the other participant of the loan can confirm by scanning; a third user scanning it is refused.                                                                  | I     |
| AC-QR-4    | Must: the manual two-tap confirmation still works if the camera is unavailable or denied.                                                                                   | E     |
| AC-QR-5    | Must: a QR return confirmation counts as both confirmed and pays out immediately (no 48 h wait), exactly once.                                                              | I     |
| AC-PHOTO-1 | Must: at handover and at return, either party can attach up to 5 photos; photos are timestamped by the server and cannot be edited or deleted afterwards.                   | I, E  |
| AC-PHOTO-2 | Must: photos are visible only to the two participants and to admins handling a dispute. EXIF location is stripped.                                                          | I     |
| AC-PHOTO-3 | Should: when a dispute is opened, the admin view shows the before and after photos side by side.                                                                            | E     |

## 17. Invite a neighbour (INV)

| ID       | Criterion                                                                                                                                                                                                             | Layer |
| -------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----- |
| AC-INV-1 | Must: each user has a personal invite link/code.                                                                                                                                                                      | E     |
| AC-INV-2 | Must: the inviter gets the invite bonus (`BONUS`, server-configured amount) only when the invitee is verified (BankID if enabled) and lives within the distance limit (`MAX_DISTANCE_KM`), and only once per invitee. | I     |
| AC-INV-3 | Must: anti-farming. Self-invites, a second account on the same BankID, or an invitee who is later found to be a duplicate pay nothing; a cap of bonuses per inviter per month (default 10) is enforced.               | I     |
| AC-INV-4 | Should: the invitee sees who invited them, and the inviter is notified when the bonus is paid.                                                                                                                        | E     |

## 18. Bundles (BUN)

| ID       | Criterion                                                                                                                                                                                                                            | Layer |
| -------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ----- |
| AC-BUN-1 | Must: an owner can group 2 or more of their own listings into a bundle (e.g. "Festpaket").                                                                                                                                           | I, E  |
| AC-BUN-2 | Must: a bundle's cost is the sum of its items' catalog points (consistent with fixed catalog pricing).                                                                                                                               | U, I  |
| AC-BUN-3 | Must: a bundle is bookable only for dates when every item in it is available; booking it books all items atomically, holds the total in one `HOLD`, and pays out the total once. If any item is unavailable the whole booking fails. | I     |
| AC-BUN-4 | Must: a single item booked inside a bundle cannot be booked separately for overlapping dates, and vice versa.                                                                                                                        | I     |
| AC-BUN-5 | Must: removing or pausing an item makes the bundle unavailable until fixed; loans already accepted are unaffected.                                                                                                                   | I     |

## 19. Impact stats and badges (IMP)

| ID         | Criterion                                                                                                                                                                                              | Layer |
| ---------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ----- |
| AC-IMP-1   | Must: each catalog type has a reference purchase price (SEK) and CO₂ figure (kg) with a cited source.                                                                                                  | U     |
| AC-IMP-2   | Must: a user's stats count only RETURNED or CLOSED loans (not cancelled, disputed or lost), once per loan, for the borrower.                                                                           | U, I  |
| AC-IMP-3   | Must: neighbourhood stats aggregate users within the area without showing any individual's data.                                                                                                       | I     |
| AC-IMP-4   | Should: the app explains how the figures are estimated (FAQ link).                                                                                                                                     | M     |
| AC-BADGE-1 | Must: "Trusted neighbour" is awarded after 10 completed loans (as lender or borrower) with an average rating ≥ 4.5 and no upheld disputes against the user. Other badges have written rules in config. | U, I  |
| AC-BADGE-2 | Must: badges are awarded once, shown on the profile, and revoked if the rules stop holding (e.g. a dispute is upheld).                                                                                 | I     |

## 20. Favourites (FAV)

| ID       | Criterion                                                                                                                                                                    | Layer |
| -------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----- |
| AC-FAV-1 | Must: a user can save and unsave listings and neighbours; favourites persist across devices.                                                                                 | I, E  |
| AC-FAV-2 | Must: when a favourited listing becomes available again (loan returned, paused listing resumed, booked dates freed), the user is notified once per change.                   | I     |
| AC-FAV-3 | Must: a user can opt in to "notify me when someone nearby lists X" (item type); a new matching listing within the distance limit (`MAX_DISTANCE_KM`) sends one notification. | I     |
| AC-FAV-4 | Must: favourites of blocked users or removed listings disappear and trigger no notifications.                                                                                | I     |

## 21. Accessibility (A11Y)

Extends AC-UX-3.

| ID        | Criterion                                                                                                                                             | Layer |
| --------- | ----------------------------------------------------------------------------------------------------------------------------------------------------- | ----- |
| AC-A11Y-1 | Must: every main flow (sign-up, search, request, accept, handover, return, rate) can be completed with VoiceOver, TalkBack, and keyboard only on web. | E, M  |
| AC-A11Y-2 | Must: the app respects the OS text size up to 200% with no clipped or overlapping text and no lost functions.                                         | E, M  |
| AC-A11Y-3 | Must: images have alt text (listing photos use the title by default); the map has a list alternative.                                                 | E     |
| AC-A11Y-4 | Must: status is never shown by colour alone (e.g. calendar booked days also have a pattern or label).                                                 | M     |
| AC-A11Y-5 | Should: reduced-motion setting disables non-essential animations.                                                                                     | E     |
| AC-A11Y-6 | Must: automated accessibility checks (axe on web) report zero serious or critical violations on main screens.                                         | E     |
