# Google Play readiness (Android)

> Draft prepared from the spec and Google's published requirements as of December 2026. Re-check Play Console before submitting: forms and policies change. Not legal advice.

## 1. Developer account

- [ ] **Organisation account recommended** (needs a D-U-N-S number). New **personal** accounts must run a **closed test with at least 12 testers for 14 days in a row** before they can apply for production access. Plan for this either way: it is a good beta.
- [ ] **EU Digital Services Act trader status**: declare it in Play Console. Traders have their contact details shown on the store listing.
- [ ] Verified developer identity and contact details.
- [ ] Package name `se.grannlan.app` (from `apps/mobile/app.json`). It cannot be changed after the first upload.
- [ ] Countries: **Sweden** at launch.
- [ ] Use Play App Signing (EAS Build handles the upload key).

## 2. Data safety form

General answers:

| Question                                                              | Answer                                                                                                            |
| --------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------- |
| Does your app collect or share any of the required user data types?   | Yes                                                                                                               |
| Is all user data encrypted in transit?                                | Yes (HTTPS/TLS to Supabase)                                                                                       |
| Do you provide a way for users to request that their data is deleted? | Yes: in the app and at the account deletion URL                                                                   |
| Data **shared** with third parties?                                   | **No.** Transfers to processors (Supabase, email/SMS/push providers) acting on our behalf do not count as sharing |

Data types (all **collected**, **not shared**, **not optional** unless noted, purpose **App functionality** unless noted):

| Category → type                                                        | Collected                                                                                  | Purpose / notes                                                                |
| ---------------------------------------------------------------------- | ------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------ |
| Location → Approximate location                                        | Yes                                                                                        | Derived from the user's address or IP address to calculate distance            |
| Location → Precise location                                            | Yes, **optional**                                                                          | "Locate me" reads device GPS only when tapped. Not collected in the background |
| Personal info → Name                                                   | Yes                                                                                        |                                                                                |
| Personal info → Email address                                          | Yes                                                                                        | Also Account management                                                        |
| Personal info → User IDs                                               | Yes                                                                                        | Account management                                                             |
| Personal info → Address                                                | Yes                                                                                        | Never shown to others                                                          |
| Personal info → Phone number                                           | Yes                                                                                        | Account management (OTP)                                                       |
| Messages → Other in-app messages                                       | Yes                                                                                        | Chat between borrower and lender                                               |
| Photos and videos → Photos                                             | Yes                                                                                        | Listings, profile, handover/return                                             |
| App activity → Other user-generated content                            | Yes                                                                                        | Listings, ratings, reports                                                     |
| App activity → Other actions                                           | Yes                                                                                        | Loans, points ledger                                                           |
| App info and performance → Crash logs, Diagnostics                     | Only if crash reporting is added. Purpose: Analytics (Google's term for crash/diagnostics) |                                                                                |
| Device or other IDs                                                    | Yes, if push tokens are stored                                                             | Push notifications                                                             |
| Financial info, Health, Contacts, Calendar, Audio, Files, Web browsing | No                                                                                         |                                                                                |

Ephemeral processing: no.

## 3. Account deletion

Google requires both:

1. **In-app path** to delete the account (Settings → Delete account), and
2. A **web page** (`https://grannlan.se/radera-konto`) where a user can request deletion **without reinstalling the app**. It must name the app and developer, list the steps, say what data is deleted and what is kept and for how long. Text for the page:

> **Radera ditt GrannLån-konto**
>
> 1. Öppna GrannLån och gå till Inställningar → Radera konto, eller
> 2. mejla elvza961@gmail.com från den e-postadress du registrerade dig med och skriv "Radera mitt konto".
>
> Pågående lån måste avslutas först. Vi raderar profil, adress, telefonnummer, e-post, annonser och bilder inom 30 dagar. Dina chattmeddelanden ersätts med "Meddelandet har tagits bort". Poängtransaktioner sparas utan koppling till dig så att poängboken går ihop. Uppgifter i en öppen tvist sparas tills tvisten är avslutad. Läs mer i vår integritetspolicy.

Add the URL under App content → Data safety → Delete account URL.

## 4. Content rating (IARC questionnaire)

- Category: **All other app types** (not a game).
- Violence, sexuality, language, controlled substances, gambling: **No**.
- Users can interact or exchange content: **Yes**.
- Shares user location with other users: answer **No** for precise location; we share only an approximate distance. If the form asks about approximate location, answer Yes and describe the 150–400 m offset.
- Digital purchases: **No**.

The IARC rating will likely be low (e.g. PEGI 3 with "Users Interact"). That is fine: **who may use the app is set by Target audience, below**.

## 5. Target audience and content

- [ ] Target age groups: **18 and over** only. This keeps the app out of the Families policy.
- [ ] Ads: **No ads**.
- [ ] Privacy policy URL.
- [ ] App access: give review **instructions and a demo account** with a fixed OTP (see `app-store.md` §6).
- [ ] News app: No. Health apps: No. Financial features: **None** (points are not a financial product; do not tick any).
- [ ] Government app: No.

## 6. User-generated content policy

Google requires apps with UGC to have terms that prohibit objectionable content, an in-app way to **report** content and users, **block** users, and moderation that acts on reports. These map to AC-SAFE-1, AC-SAFE-2, AC-MOD-1 and AC-MOD-2. Accept the terms in-app before users can post (AC-TERMS-1).

## 7. Technical

- [ ] Target the API level Google currently requires for new apps (check Play Console; the current Expo SDK targets it by default).
- [ ] Android 13+ notification permission (`POST_NOTIFICATIONS`) asked in context.
- [ ] Use the Android photo picker so no broad media permission (`READ_MEDIA_IMAGES`) is needed; Google restricts that permission.
- [ ] Request `ACCESS_COARSE_LOCATION` and `ACCESS_FINE_LOCATION` at runtime only when the user taps "Locate me". **Never** `ACCESS_BACKGROUND_LOCATION`: it triggers Google's separate location review.

## 8. Store listing

Copy in [`listing-copy.md`](listing-copy.md). Assets: 512 × 512 icon, 1024 × 500 feature graphic, at least 2 phone screenshots.
