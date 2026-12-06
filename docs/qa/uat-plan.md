# UAT plan

User acceptance testing checks that GrannLån works for real neighbours, end to end, on real devices. It runs after the automated suites are green on a staging build.

## Entry criteria

- All **Must** acceptance criteria tagged U or I pass in CI.
- No open blocker or critical bugs.
- Staging is seeded with the test data below and the ledger reconciliation check (AC-PTS-11/12) reports zero mismatches.
- Builds are available on TestFlight (iOS), Play internal testing (Android) and a staging URL (web).

## Exit criteria (sign-off)

- Every scenario below passed on at least one iOS device, one Android device and one desktop browser.
- Zero open blocker/critical bugs; majors have an agreed fix date.
- At least 4 of 5 first-time testers complete UAT-01 to UAT-03 without help (AC-UX-2).
- Ledger reconciliation still reports zero mismatches after the UAT session.
- Elvis signs off.

## Test area and personas

All addresses are in a fictional cluster around one centre point on staging. Distances are measured from **Anna**. Cecilia, David and Eva test a user-chosen 5 km radius; Hugo, Ingrid and Jonas test the 10 km cap.

| Persona | Distance from Anna | Starting points | Role in tests                                |
| ------- | ------------------ | --------------- | -------------------------------------------- |
| Anna    | 0 km               | 10              | Main borrower                                |
| Bertil  | 0.8 km             | 10              | Lender with drill (6) and ladder (8)         |
| Cecilia | 4.9 km             | 10              | Lender with trailer (20), just inside radius |
| David   | 5.0 km exactly     | 10              | Lender with screwdriver (3), boundary        |
| Eva     | 5.2 km             | 10              | Lender with chairs (2), just outside radius  |
| Fredrik | 1.5 km             | 3               | Low-balance borrower                         |
| Hugo    | 9.9 km             | 10              | Lender, just inside the cap                  |
| Ingrid  | 10.0 km exactly    | 10              | Lender, cap boundary                         |
| Jonas   | 10.2 km            | 10              | Lender, outside the cap                      |
| Karin   | 1 km               | 98              | Lender near the balance cap                  |
| Greta   | new                | —               | Unregistered, used for sign-up tests         |

## Scenarios

Each scenario lists steps and the expected result. Record pass/fail, device, build and a screenshot for any failure.

### UAT-01 Sign up and starting points (AC-AUTH-2, 4, 5, AC-PTS-1)

1. As Greta, sign up with email, password and address.
2. Before verifying, try to open a listing and request it. **Expected:** blocked with a prompt to verify.
3. Verify email (and BankID if enabled). **Expected:** balance shows 10 points; history shows one "Startpoäng +10" row.
4. Sign out and in again. **Expected:** still 10, still one row.

### UAT-02 Find nearby items (AC-SRCH-1, 2, 3, 5, 9)

1. As Anna, set the radius to 5 km. **Expected:** Bertil's, Cecilia's and David's items appear; Eva's do not; Anna's own listings do not.
   1b. Set the radius to 10 km. **Expected:** Hugo's and Ingrid's items also appear; Jonas's never do.
   1c. Set the radius back to Auto. **Expected:** the app shows which radius it picked, and it matches the smallest option with at least 20 items in the seed data.
2. Set radius to 1 km. **Expected:** only Bertil's items.
3. Open the map. **Expected:** pins are approximate (not on the exact house) and stay in the same place after refresh.
4. Search "borr". **Expected:** the drill appears.

### UAT-03 Request with dates (AC-DATE-1, 2, 6)

1. As Anna, open Bertil's drill and pick dates outside its availability. **Expected:** dates are disabled.
2. Pick valid dates and send a request. **Expected:** request shows as "Väntar"; balance still 10 (nothing held yet).

### UAT-04 Accept, hold and chat (AC-PTS-4, AC-LOAN-6, AC-NOTIF-1)

1. As Bertil, open the notification. **Expected:** it leads to Anna's request.
2. Accept. **Expected:** Anna gets a notification; Anna's balance shows 4 available, 6 reserved; Bertil's balance unchanged.
3. Send chat messages both ways. **Expected:** delivered in order, visible only to the two of them.

### UAT-05 Handover and return pays the lender (AC-LOAN-4, AC-PTS-6)

1. Bertil confirms handover. **Expected:** state unchanged until Anna also confirms.
2. Anna confirms. **Expected:** loan shows "Utlånad".
3. Anna confirms return, then Bertil confirms. **Expected:** Anna 4 available, 0 reserved; Bertil 16 available.
4. Both rate each other. **Expected:** ratings appear on profiles.

### UAT-06 Not enough points (AC-PTS-3)

1. As Fredrik (3 points), request Bertil's drill (6). **Expected:** refused with a message stating balance and cost.
2. Request David's screwdriver (3). **Expected:** allowed.

### UAT-07 No double spend (AC-PTS-7, AC-DATE-4)

1. Give Anna exactly 6 available. Anna requests Bertil's drill (6) and a 6-point item from Cecilia for the same dates.
2. Bertil and Cecilia tap Accept at the same moment on two devices.
3. **Expected:** one succeeds, the other sees "Låntagaren har inte tillräckligt med poäng". Anna has 0 available, 6 reserved. Never negative.

### UAT-08 Overlapping bookings (AC-DATE-3, 5)

1. Anna requests the ladder 10–12 Jan; Fredrik requests it 12–14 Jan.
2. Bertil accepts Anna's. **Expected:** Fredrik's is auto-declined and he is notified.
3. Fredrik requests 13–14 Jan. **Expected:** allowed.

### UAT-09 Cancel and decline (AC-PTS-5, 9)

1. Bertil declines a request. **Expected:** no balance change for anyone.
2. Bertil accepts another, then Anna cancels before handover. **Expected:** the full cost returns to Anna's available.

### UAT-10 Double tap and flaky network (AC-PTS-8)

1. Turn on airplane mode mid-tap on "Bekräfta återlämning", turn it off, and tap again.
2. **Expected:** points are paid once; history shows one payout row.

### UAT-11 Dispute (AC-LOAN-8)

1. During a loan, Bertil opens a dispute ("ej återlämnad").
2. **Expected:** points stay reserved; neither can confirm return; admin sees the case.

### UAT-12 Privacy (AC-AUTH-12, AC-SAFE-2, 3, 4)

1. Inspect any listing or profile as another user (web dev tools on web). **Expected:** no exact address or coordinates in the response.
2. Anna blocks Bertil. **Expected:** they no longer see each other's listings.
3. Export data. **Expected:** file contains profile, loans, ledger, messages.
4. Delete account with an active loan. **Expected:** blocked with explanation. Close the loan and retry. **Expected:** deleted; ledger totals still reconcile.

### UAT-13 Language and accessibility (AC-UX-1, 3, 4)

1. Switch to English and back. **Expected:** no raw keys like `loan.accept.title`.
2. Use VoiceOver (iOS) and TalkBack (Android) to request an item. **Expected:** every button is announced.
3. Run the web build at 360 px width. **Expected:** no horizontal scrolling or clipped buttons.

### UAT-14 Automatic payout after 48 h (AC-LOAN-4a to 4d)

1. During a loan, Bertil confirms return; Anna does nothing.
2. **Expected:** Anna is notified with the objection deadline. On staging, fast-forward the clock 47 h: no payout. Fast-forward to 48 h: Bertil is paid once.
3. Repeat, but Anna taps "Invänd" within 48 h. **Expected:** loan is disputed, no payout.

### UAT-15 Looking for, waitlist and groups (AC-WANT, AC-RES, AC-GRP)

1. Fredrik posts "Söker: tältsäng". Bertil answers with a new listing. **Expected:** Fredrik is notified and can request it.
2. Anna joins the waitlist for a booked ladder; the booking is cancelled. **Expected:** Anna is notified.
3. Bertil creates group "BRF Linden", invites Anna, and posts a group-only drill. **Expected:** Anna sees it; Cecilia does not, even via a direct link.

### UAT-16 Moderation and terms (AC-MOD, AC-TERMS)

1. Try to list "luftgevär". **Expected:** blocked or flagged.
2. Report a listing; as admin, hide it. **Expected:** gone from search; action logged.
3. Publish new terms. **Expected:** users must accept on next launch.
4. Open the FAQ signed out, in both languages.

### UAT-17 Settings (AC-SET)

1. Switch to English; restart; sign in on another device. **Expected:** English everywhere, including the next push.
2. Set Dark, then System, and toggle OS dark mode. **Expected:** the app follows live; maps and date pickers are readable.

### UAT-18 QR handover with photos (AC-QR, AC-PHOTO)

1. At pickup, Bertil shows the QR code and adds two photos; Anna scans it. **Expected:** loan is on loan after one scan.
2. Anna scans the same code again, and Cecilia scans a screenshot of it. **Expected:** both refused.
3. At return, scan the return QR. **Expected:** Bertil is paid immediately, once.

### UAT-19 Invite, bundles and favourites (AC-INV, AC-BUN, AC-FAV)

1. Anna invites Greta; Greta verifies. **Expected:** Anna gets the bonus once. Anna invites herself with a second email. **Expected:** nothing paid.
2. Bertil bundles drill and ladder (14 points). Fredrik books it while the ladder is booked. **Expected:** refused. Book free dates. **Expected:** 14 held once, both items booked.
3. Anna favourites the booked ladder. When it is returned, **Expected:** Anna gets one notification.

### UAT-20 Impact, badges and accessibility (AC-IMP, AC-BADGE, AC-A11Y)

1. After completed loans, check Anna's stats. **Expected:** only returned loans counted.
2. Seed a user with 10 good loans. **Expected:** "Trusted neighbour" badge.
3. Set OS text size to maximum and run UAT-03 with a screen reader. **Expected:** completes, nothing clipped.

### UAT-21 Economy rules (AC-PTS-16, 18, 19, 20)

1. As Greta (new, 10 points), create 4 listings. **Expected:** no bonus yet. Lend each one once and complete the returns. **Expected:** +3 for each of the first 3 listings on top of the payout, nothing for the 4th; a second loan of the same listing pays no bonus; a loan resolved as lost pays no bonus.
2. On staging, set Fredrik to 4 points and run the monthly top-up twice. **Expected:** +2 once; balance 6.
3. Karin (98) lends a drill (6) and the return completes. **Expected:** Karin ends at 100, the borrower is charged 6, and history shows that 4 points were not credited because of the cap. Repeat with Karin at exactly 100. **Expected:** the return still completes with 0 credited.
4. Try to list an item without an estimated value. **Expected:** refused; with a value it is accepted.

## Bug severity

| Severity | Meaning                                          | Example                                      |
| -------- | ------------------------------------------------ | -------------------------------------------- |
| Blocker  | Points wrong, data leak, or core flow impossible | Balance goes negative; exact address exposed |
| Critical | Core flow broken for some users or platforms     | Android can't confirm return                 |
| Major    | Feature wrong but has a workaround               | Date filter ignores the end date             |
| Minor    | Cosmetic or copy                                 | Misaligned icon, typo                        |
