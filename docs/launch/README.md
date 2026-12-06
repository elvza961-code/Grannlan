# Launch readiness

> Drafts, not legal advice. Store rules were checked in December 2026 and change often: re-read the official pages before submitting.

| File                                                 | Contents                                                                                                |
| ---------------------------------------------------- | ------------------------------------------------------------------------------------------------------- |
| [`listing-copy.md`](listing-copy.md)                 | Store name, subtitle, descriptions, keywords and screenshot plan (Swedish and English)                  |
| [`app-store.md`](app-store.md)                       | iOS: App Privacy labels, age rating, review guidelines, permission strings, review notes                |
| [`google-play.md`](google-play.md)                   | Android: Data safety form, account deletion page, IARC rating, target audience                          |
| [`neighbourhood-launch.md`](neighbourhood-launch.md) | GL-76/GL-77: launch one neighbourhood at a time, opening threshold, seeding with real listings, metrics |
| [`TODO.md`](TODO.md)                                 | Deferred items: org. number, postal address, first neighbourhood                                        |
| [`check-lengths.py`](check-lengths.py)               | Checks the listing copy against store character limits                                                  |
| [`../legal/`](../legal/)                             | Terms of use, privacy policy and FAQ                                                                    |

## Release blockers outside the code

These must be done before the first store submission. Most of them have lead time.

| #   | Item                                                                                                      | Owner             | Lead time       |
| --- | --------------------------------------------------------------------------------------------------------- | ----------------- | --------------- |
| 1   | Decide the legal entity (enskild firma or AB) and get an org. number                                      | Elvis             | Days to weeks   |
| 2   | D-U-N-S number (needed for organisation accounts on both stores)                                          | Elvis             | Up to ~2 weeks  |
| 3   | Apple Developer Program and Google Play Console accounts, DSA trader status on both                       | Elvis             | Days            |
| 4   | Google Play closed test: 12+ testers for 14 days (personal accounts only)                                 | Elvis + testers   | 14 days minimum |
| 5   | Domain and public web pages: privacy, terms, FAQ/support, account deletion                                | Fullstack         | Days            |
| 6   | Supabase project in an EU region (eu-north-1) and the Supabase DPA accepted                               | Fullstack         | Hours           |
| 7   | Choose email, SMS, map/geocoding and crash-reporting providers; sign their DPAs; fill the processor table | Fullstack + Elvis | Days            |
| 8   | Lawyer review of terms and privacy policy                                                                 | Elvis             | 1–3 weeks       |
| 9   | Record of processing activities (art. 30 register), short internal doc                                    | Elvis             | Hours           |
| 10  | Demo account with a fixed OTP and seeded listings for app review                                          | Fullstack         | Hours           |
| 11  | Screenshots and feature graphic                                                                           | Design            | Days            |

## Product requirements the stores and GDPR depend on

These are already in the QA acceptance criteria and must ship in the first version:

- Accept terms and privacy at sign-up, store version and time; re-accept on change (AC-TERMS-1, AC-TERMS-2).
- Terms and FAQ reachable from Settings, the loan screen, and FAQ without signing in (AC-TERMS-3, AC-TERMS-4).
- **In-app account deletion** (AC-SAFE-4) and **data export** (AC-SAFE-3).
- Report, block, banned-items filter and admin moderation queue (AC-SAFE-1, AC-SAFE-2, AC-MOD-1, AC-MOD-2).
- Approximate location only, EXIF stripped (AC-SRCH-5, AC-LIST-7, AC-PHOTO-2).
- Age 18+ confirmation at sign-up (a checkbox "Jag är minst 18 år" is enough until BankID).
- Points rules shown in the terms: monthly top-up to 6, +3 listing bonus (first 3 listings, paid on first loan), 100-point cap with a warning near it, free points only for verified accounts.
- Estimated value in SEK on every listing, shown to borrowers (no upper limit), and lost items handled as disputes ("Item not returned" / "Item lost" reasons) resolved by support as `lost`.
- Distance: auto radius by default, manual up to 10 km.

## Go-to-market (from the research)

Launch one neighbourhood at a time and seed it with real listings before opening it. Keep store availability to Sweden, but run the closed test (and TestFlight) in the first neighbourhood so the 12 Google Play testers are also the first real users.

## Open questions for Elvis

1. EZ Solutions: organisation number and postal address for `[TODO: ORG.NR]` and `[TODO: ADRESS]`. Is EZ Solutions registered (enskild firma or AB)? Store accounts and DSA trader status need the registered details.
2. Consider a domain email (e.g. `hej@grannlan.se`) instead of a personal Gmail address before launch; the published address appears on store pages.
3. BankID: required for every new account, or optional for a "Verified neighbour" badge? The terms allow either.
4. Retention periods marked "(förslag)" in the privacy policy.
5. iPad support: keep `supportsTablet: true` (needs iPad screenshots) or turn it off for v1?
