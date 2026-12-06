# App Store readiness (iOS)

> Draft prepared from the spec and Apple's published requirements as of December 2026. Re-check App Store Connect before submitting: the questionnaires change. Not legal advice.

## 1. Account and app record

- [ ] Apple Developer Program membership. **Enrol as an organisation** (needs a D-U-N-S number) if a company runs GrannLån; as an individual, your own name is shown as the seller.
- [ ] **EU Digital Services Act trader status.** Required to distribute in the EU. If you declare yourself a trader, your address, phone and email are shown on the product page. Using a company address avoids publishing a home address.
- [ ] Bundle ID `se.grannlan.app` (from `apps/mobile/app.json`).
- [ ] Primary language Swedish; add English (U.K.).
- [ ] Availability: **Sweden only** at launch (the app only works with Swedish addresses).
- [ ] Price: free. No in-app purchases.

## 2. App Privacy ("nutrition label")

Answer **"Yes, we collect data"**. Nothing is used for tracking. All items below are **linked to the user** and used for **App Functionality** only, unless stated.

| Apple data type                                                      | Collected?                                                                                                                   | Why / notes                                                                                                           |
| -------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------- |
| Contact Info → Name                                                  | Yes                                                                                                                          | Profile                                                                                                               |
| Contact Info → Email Address                                         | Yes                                                                                                                          | Sign-in, notifications                                                                                                |
| Contact Info → Phone Number                                          | Yes                                                                                                                          | Sign-in (OTP)                                                                                                         |
| Contact Info → Physical Address                                      | Yes                                                                                                                          | Distance calculation. Never shown to others                                                                           |
| Location → Precise Location                                          | **Yes**                                                                                                                      | "Locate me" reads device GPS when the user taps it. Linked to the user, App Functionality. Not used in the background |
| Location → Coarse Location                                           | **Yes**                                                                                                                      | Approximate position from the IP address when GPS permission is not given                                             |
| User Content → Photos or Videos                                      | Yes                                                                                                                          | Listing, profile, handover and return photos                                                                          |
| User Content → Emails or Text Messages                               | Yes                                                                                                                          | In-app chat                                                                                                           |
| User Content → Other User Content                                    | Yes                                                                                                                          | Listings, ratings, reports, disputes                                                                                  |
| Identifiers → User ID                                                | Yes                                                                                                                          | Account ID                                                                                                            |
| Identifiers → Device ID                                              | Yes, if push tokens are stored                                                                                               | Push notifications                                                                                                    |
| Usage Data → Product Interaction                                     | Only if analytics are added                                                                                                  |                                                                                                                       |
| Diagnostics → Crash Data / Performance Data                          | Yes, if crash reporting (e.g. Sentry) is added. Purpose: App Functionality. Can be "not linked" if user IDs are not attached |                                                                                                                       |
| Sensitive Info                                                       | No                                                                                                                           |                                                                                                                       |
| Financial Info, Health, Contacts, Browsing/Search History, Purchases | No                                                                                                                           | Points are not a purchase                                                                                             |

**Tracking: No.** No ads, no data brokers, no third-party SDKs that track. Keep `NSUserTrackingUsageDescription` out of the app.

Also required:

- [ ] **Privacy Policy URL** (public web page, Swedish and English).
- [ ] **Privacy manifest** (`PrivacyInfo.xcprivacy`): Expo SDK generates one; check that every required-reason API used by dependencies is declared (`expo.ios.privacyManifests` in `app.json`).

## 3. Age rating

Apple's age rating system has 4+, 9+, 13+, 16+ and 18+, and the questionnaire asks about in-app controls, capabilities (user-generated content, messaging, chat), and medical, wellness and violence content.

Suggested answers:

| Question area                                                                            | Answer                                                                                |
| ---------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------- |
| Violence, sexual content, profanity, horror, drugs, gambling, contests, medical/wellness | None                                                                                  |
| Unrestricted web access                                                                  | No                                                                                    |
| User-generated content                                                                   | **Yes** (listings, photos, ratings)                                                   |
| Messaging and chat                                                                       | **Yes** (between two users in a loan)                                                 |
| Advertising                                                                              | No                                                                                    |
| Age assurance / parental controls                                                        | Age is self-declared at sign-up (18+); one-time BankID verification later confirms it |

**Recommendation:** set the rating to **18+** (choose a higher rating than calculated if the calculator gives less), to match the 18+ rule in the terms. This also keeps the app out of the Kids category rules.

## 4. Review guidelines that apply

| Guideline                      | What GrannLån needs                                                                                                                                                                                                                                                                     | Spec / QA reference                      |
| ------------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------- |
| **5.1.1(v) Account deletion**  | Delete the account **from inside the app** (not only by email). Must delete the account and associated data, not just deactivate it. Can ask for confirmation. If loans are open, explain what must happen first.                                                                       | AC-SAFE-4                                |
| **5.1.1 Data collection**      | Privacy policy link in the app and in App Store Connect. Only ask for permissions you use, with clear purpose strings.                                                                                                                                                                  | AC-TERMS-1                               |
| **1.2 User-generated content** | A way to filter objectionable content, **report** content, **block** users, and published contact info. Act on reports quickly (Apple expects within 24 h for objectionable content).                                                                                                   | AC-SAFE-1, AC-SAFE-2, AC-MOD-1, AC-MOD-2 |
| **3.1.1 In-app purchase**      | Points cannot be bought. If that ever changes, it must use In-App Purchase. Do not mention buying points anywhere.                                                                                                                                                                      | Spec §7                                  |
| **4.8 Login services**         | Not required while only email/phone OTP are used. BankID is used once to verify identity, not as a login service. If Google or Facebook sign-in is added, Sign in with Apple (or an equivalent private option) must be added too. BankID is exempt as an identity verification service. | Spec: Verification                       |
| **2.1 App completeness**       | Reviewers must be able to sign in. Provide a **demo account** that works without receiving a real OTP (see §6).                                                                                                                                                                         |                                          |
| **4.2 Minimum functionality**  | Make sure the reviewer sees listings: seed demo listings near the demo account's address.                                                                                                                                                                                               |                                          |

## 5. Permissions and Info.plist strings (Swedish primary, English localised)

| Permission                  | Key                                   | Swedish text                                                                                                                           | English text                                                                                                                |
| --------------------------- | ------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------- |
| Camera                      | `NSCameraUsageDescription`            | GrannLån använder kameran när du fotograferar saker du lånar ut och sakens skick vid överlämning.                                      | GrannLån uses the camera to photograph items you lend and their condition at handover.                                      |
| Photos                      | `NSPhotoLibraryUsageDescription`      | GrannLån behöver tillgång till dina bilder så att du kan lägga till bilder i annonser.                                                 | GrannLån needs access to your photos so you can add pictures to listings.                                                   |
| Location (when in use only) | `NSLocationWhenInUseUsageDescription` | GrannLån använder din plats när du trycker på "Hitta min plats", för att visa saker nära dig. Din exakta plats visas aldrig för andra. | GrannLån uses your location when you tap "Locate me", to show items near you. Your exact location is never shown to others. |
| Push                        | (system prompt)                       | Ask in context, e.g. after the first request is sent                                                                                   |                                                                                                                             |

Set `ITSAppUsesNonExemptEncryption` to `false` (the app only uses standard HTTPS), so export compliance does not block each build.

## 6. App Review information

- [ ] Demo account: a test email or phone number where Supabase Auth accepts a fixed OTP (Supabase supports test phone numbers with fixed OTPs). Keep it limited to a seeded demo area.
- [ ] Review notes (paste):

> GrannLån lets neighbours in Sweden lend items to each other for points. Points have no cash value and cannot be bought. Sign in with the demo account below; the OTP code is fixed. The demo account has 10 points and is placed in a seeded area with sample listings (the app launches one neighbourhood at a time, so other areas may show few items). Account deletion: Settings → Delete account. Reporting and blocking: the ⋯ menu on any profile, listing or chat.

- [ ] Contact name, phone and email for the reviewer.

## 7. Before you press Submit

- [ ] Legal pages live at the URLs in `listing-copy.md`.
- [ ] Support page reachable without signing in, with an email address.
- [ ] Screenshots for iPhone 6.9" and iPad 13" (`supportsTablet: true`; set it to `false` if you do not want to support iPad).
- [ ] TestFlight round with real neighbours before release.
